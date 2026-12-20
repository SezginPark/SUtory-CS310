import 'dart:async';

import 'package:sutory/models/app_user.dart';
import 'package:sutory/services/auth_service.dart';
import 'package:sutory/services/user_service.dart';

/// Password that the fake treats as wrong, to test the error message.
const String fakeWrongPassword = 'wrongpass';

/// Id the fake gives the account for [email].
String fakeUid(String email) => 'uid_${email.trim().toLowerCase()}';

/// [AuthService] for tests, so they run without Firebase.
///
/// Logging in with any email works (as if the account already existed and
/// was verified), except with [fakeWrongPassword]. A new account from
/// [signUp] starts unverified; [reload] marks it verified, as if the user
/// had opened the link in the email.
class FakeAuthService implements AuthService {
  final StreamController<AuthAccount?> _changes =
      StreamController<AuthAccount?>.broadcast();
  final Set<String> _signedUpEmails = <String>{};

  AuthAccount? _current;

  /// How many verification emails were "sent".
  int verificationEmailsSent = 0;

  /// Accounts that log in with an unverified email, like the admin
  /// account (its address has no mailbox).
  final Set<String> unverifiedEmails = <String>{};

  @override
  Stream<AuthAccount?> accountChanges() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  AuthAccount? get currentAccount => _current;

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    if (password == fakeWrongPassword) {
      throw const AuthException('Wrong email or password.');
    }
    final bool verified =
        !_signedUpEmails.contains(email) && !unverifiedEmails.contains(email);
    return _setCurrent(
      AuthAccount(uid: fakeUid(email), email: email, emailVerified: verified),
    );
  }

  @override
  Future<AuthAccount> signUp({
    required String email,
    required String password,
  }) async {
    if (_signedUpEmails.contains(email)) {
      throw const AuthException(
        'An account with this email already exists. Try logging in.',
      );
    }
    _signedUpEmails.add(email);
    return _setCurrent(
      AuthAccount(uid: fakeUid(email), email: email, emailVerified: false),
    );
  }

  @override
  Future<void> sendEmailVerification() async => verificationEmailsSent++;

  /// Emails that a "reset your password" link was sent to.
  final List<String> passwordResetsSent = <String>[];

  @override
  Future<void> sendPasswordReset(String email) async {
    passwordResetsSent.add(email.trim());
  }

  @override
  Future<AuthAccount?> reload() async {
    final AuthAccount? current = _current;
    if (current == null) return null;
    _signedUpEmails.remove(current.email);
    return _setCurrent(
      AuthAccount(uid: current.uid, email: current.email, emailVerified: true),
    );
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }

  AuthAccount _setCurrent(AuthAccount account) {
    _current = account;
    _changes.add(account);
    return account;
  }
}

/// [UserService] for tests that keeps the profiles in a map.
class FakeUserService implements UserService {
  FakeUserService([Iterable<AppUser> users = const <AppUser>[]]) {
    for (final AppUser user in users) {
      this.users[user.id] = user;
    }
  }

  final Map<String, AppUser> users = <String, AppUser>{};

  @override
  Future<AppUser?> getUser(String uid) async => users[uid];

  @override
  Future<void> saveUser(AppUser user) async => users[user.id] = user;

  /// `savedPostIds` of each user, oldest first like in Firestore.
  final Map<String, List<String>> saved = <String, List<String>>{};

  /// `goingEventIds` of each user.
  final Map<String, List<String>> going = <String, List<String>>{};

  /// `mutedNotifications` of each user.
  final Map<String, List<String>> muted = <String, List<String>>{};

  /// `blockedUserIds` of each user.
  final Map<String, List<String>> blocked = <String, List<String>>{};

  @override
  Future<void> setBlocked(String uid, String otherId, bool value) async {
    _setInList(blocked.putIfAbsent(uid, () => <String>[]), otherId, value);
  }

  /// `hiddenPostIds` of each user.
  final Map<String, List<String>> hidden = <String, List<String>>{};

  @override
  Future<void> setPostHidden(String uid, String postId, bool value) async {
    _setInList(hidden.putIfAbsent(uid, () => <String>[]), postId, value);
  }

  /// `bans/{uid}`: who banned each banned user.
  final Map<String, String> bans = <String, String>{};
  final StreamController<Set<String>> _banChanges =
      StreamController<Set<String>>.broadcast();

  @override
  Stream<Set<String>> watchBannedUserIds() async* {
    yield bans.keys.toSet();
    yield* _banChanges.stream;
  }

  @override
  Future<bool> isBanned(String uid) async => bans.containsKey(uid);

  @override
  Future<void> setBanned(
    String uid,
    bool banned, {
    required String byUid,
  }) async {
    if (banned) {
      bans[uid] = byUid;
    } else {
      bans.remove(uid);
    }
    _banChanges.add(bans.keys.toSet());
  }

  @override
  Stream<List<AppUser>> watchAllUsers() async* {
    yield users.values.toList();
  }

  @override
  Future<void> saveProfileDetails(
    String uid, {
    required String bio,
    required String photo,
  }) async {
    final AppUser? user = users[uid];
    if (user != null) users[uid] = user.copyWith(bio: bio, photo: photo);
  }

  @override
  Future<UserLibrary> loadLibrary(String uid) async {
    return UserLibrary.fromMap(<String, dynamic>{
      'savedPostIds': saved[uid] ?? <String>[],
      'goingEventIds': going[uid] ?? <String>[],
      'mutedNotifications': muted[uid] ?? <String>[],
      'blockedUserIds': blocked[uid] ?? <String>[],
      'hiddenPostIds': hidden[uid] ?? <String>[],
    });
  }

  @override
  Future<void> setPostSaved(String uid, String postId, bool value) async {
    _setInList(saved.putIfAbsent(uid, () => <String>[]), postId, value);
  }

  @override
  Future<void> setGoing(String uid, String eventId, bool value) async {
    _setInList(going.putIfAbsent(uid, () => <String>[]), eventId, value);
  }

  @override
  Future<void> setNotificationTypeMuted(
    String uid,
    String type,
    bool value,
  ) async {
    _setInList(muted.putIfAbsent(uid, () => <String>[]), type, value);
  }

  /// Like Firestore's arrayUnion / arrayRemove.
  static void _setInList(List<String> list, String id, bool add) {
    if (add) {
      if (!list.contains(id)) list.add(id);
    } else {
      list.remove(id);
    }
  }
}
