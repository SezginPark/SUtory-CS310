import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/firestore_fields.dart';

/// What a user keeps for themselves: the posts they saved, most recently
/// saved first, the events they said they are going to and the types of
/// notifications they turned off.
class UserLibrary {
  const UserLibrary({
    this.savedPostIds = const <String>[],
    this.goingEventIds = const <String>[],
    this.mutedNotificationTypes = const <String>[],
    this.blockedUserIds = const <String>[],
    this.hiddenPostIds = const <String>[],
  });

  final List<String> savedPostIds;
  final List<String> goingEventIds;

  /// Names of the notification types the user turned off in Settings ->
  /// Notifications, like `upvote`. The Cloud Function reads the same list
  /// and sends no push for these types.
  final List<String> mutedNotificationTypes;

  /// Users this user blocked: their posts, comments and messages are
  /// hidden, and the security rules stop them from sending messages.
  final List<String> blockedUserIds;

  /// Posts the user hid with "Hide post": they are not shown to them.
  final List<String> hiddenPostIds;

  /// Reads the lists from a `users/{uid}` document. In Firestore the saved
  /// posts are stored oldest first (new ones are appended), so they are
  /// turned around here.
  factory UserLibrary.fromMap(Map<String, dynamic>? map) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    return UserLibrary(
      savedPostIds: readStrings(data['savedPostIds']).reversed.toList(),
      goingEventIds: readStrings(data['goingEventIds']),
      mutedNotificationTypes: readStrings(data['mutedNotifications']),
      blockedUserIds: readStrings(data['blockedUserIds']),
      hiddenPostIds: readStrings(data['hiddenPostIds']),
    );
  }
}

/// Reads and writes user profiles. The app uses [FirestoreUserService];
/// tests use a fake that keeps the users in memory.
abstract class UserService {
  /// Creates or updates `users/{user.id}`.
  Future<void> saveUser(AppUser user);

  /// The profile for [uid], or null if it was never created.
  Future<AppUser?> getUser(String uid);

  /// The user's saved posts and the events they are going to, so both
  /// are still there after the app is closed or on another phone.
  Future<UserLibrary> loadLibrary(String uid);

  /// Saves the post for later, or takes it out of the saved list.
  Future<void> setPostSaved(String uid, String postId, bool saved);

  /// Remembers that the user is going to the event, or takes it back.
  Future<void> setGoing(String uid, String eventId, bool going);

  /// Turns a type of notification off ([muted]) or back on, by its name.
  Future<void> setNotificationTypeMuted(String uid, String type, bool muted);

  /// Saves the bio and the profile photo (a data link, or empty for none)
  /// from Edit profile.
  Future<void> saveProfileDetails(
    String uid, {
    required String bio,
    required String photo,
  });

  /// Blocks [otherId] for the user, or unblocks them.
  Future<void> setBlocked(String uid, String otherId, bool blocked);

  /// Hides the post for the user ("Hide post"), or shows it again.
  Future<void> setPostHidden(String uid, String postId, bool hidden);

  /// The ids of the banned users (`bans/{uid}`), kept up to date. A banned
  /// user cannot use the app and their posts and comments are hidden.
  Stream<Set<String>> watchBannedUserIds();

  /// Whether [uid] is banned. Asked once at login.
  Future<bool> isBanned(String uid);

  /// An app moderator ([byUid]) bans [uid], or lifts the ban.
  Future<void> setBanned(String uid, bool banned, {required String byUid});

  /// Every profile, for the Users list of the Admin panel.
  Stream<List<AppUser>> watchAllUsers();
}

/// [UserService] backed by the `users` collection in Cloud Firestore.
/// Each document id is the user's Firebase Auth id. The saved posts are in
/// `savedPostIds`, the events in `goingEventIds` and the notification types
/// that are turned off in `mutedNotifications`; only the user can change
/// their own document (see `firestore.rules`).
class FirestoreUserService implements UserService {
  FirestoreUserService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  CollectionReference<Map<String, dynamic>> get _users =>
      (_firestoreOverride ?? FirebaseFirestore.instance).collection('users');

  @override
  Future<void> saveUser(AppUser user) {
    return _users.doc(user.id).set(user.toMap(), SetOptions(merge: true));
  }

  @override
  Future<AppUser?> getUser(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _users
        .doc(uid)
        .get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;

    // Firestore returns dates as Timestamps; the model expects DateTime.
    final Map<String, dynamic> map = Map<String, dynamic>.of(data);
    final Object? joinedAt = map['joinedAt'];
    if (joinedAt is Timestamp) map['joinedAt'] = joinedAt.toDate();
    return AppUser.fromMap(uid, map);
  }

  @override
  Future<UserLibrary> loadLibrary(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _users
        .doc(uid)
        .get();
    return UserLibrary.fromMap(snapshot.data());
  }

  @override
  Future<void> setPostSaved(String uid, String postId, bool saved) {
    return _setInList(uid, 'savedPostIds', postId, saved);
  }

  @override
  Future<void> setGoing(String uid, String eventId, bool going) {
    return _setInList(uid, 'goingEventIds', eventId, going);
  }

  @override
  Future<void> setNotificationTypeMuted(String uid, String type, bool muted) {
    return _setInList(uid, 'mutedNotifications', type, muted);
  }

  @override
  Future<void> saveProfileDetails(
    String uid, {
    required String bio,
    required String photo,
  }) {
    return _users.doc(uid).set(<String, Object?>{
      'bio': bio,
      'photo': photo,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> setBlocked(String uid, String otherId, bool blocked) {
    return _setInList(uid, 'blockedUserIds', otherId, blocked);
  }

  @override
  Future<void> setPostHidden(String uid, String postId, bool hidden) {
    return _setInList(uid, 'hiddenPostIds', postId, hidden);
  }

  CollectionReference<Map<String, dynamic>> get _bans =>
      (_firestoreOverride ?? FirebaseFirestore.instance).collection('bans');

  @override
  Stream<Set<String>> watchBannedUserIds() {
    return _bans.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) => <String>{
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          doc.id,
      },
    );
  }

  @override
  Future<bool> isBanned(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> doc = await _bans
        .doc(uid)
        .get();
    return doc.exists;
  }

  @override
  Future<void> setBanned(String uid, bool banned, {required String byUid}) {
    if (!banned) return _bans.doc(uid).delete();
    return _bans.doc(uid).set(<String, Object?>{
      'bannedBy': byUid,
      'bannedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<List<AppUser>> watchAllUsers() {
    return _users.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) => <AppUser>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          AppUser.fromMap(doc.id, _withJoinedAt(doc.data())),
      ],
    );
  }

  /// Firestore returns dates as Timestamps; the model expects DateTime.
  static Map<String, dynamic> _withJoinedAt(Map<String, dynamic> data) {
    final Map<String, dynamic> map = Map<String, dynamic>.of(data);
    final Object? joinedAt = map['joinedAt'];
    if (joinedAt is Timestamp) map['joinedAt'] = joinedAt.toDate();
    return map;
  }

  /// Adds [id] to the end of the list field, or removes it. Only that one
  /// id changes, so saving on two phones at once loses nothing.
  Future<void> _setInList(String uid, String field, String id, bool add) {
    return _users.doc(uid).set(<String, Object?>{
      field: add
          ? FieldValue.arrayUnion(<String>[id])
          : FieldValue.arrayRemove(<String>[id]),
    }, SetOptions(merge: true));
  }
}
