import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/club_event.dart';
import '../models/community.dart';

/// Thrown by a [CommunityService] with a message that can be shown to the
/// user.
class CommunityException implements Exception {
  const CommunityException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Loads the communities and saves who is in them.
///
/// Every community is a document in `communities/{id}`. Its `memberIds`
/// list holds the ids of all members and `requestIds` the users waiting to
/// join a private community, so every user's Join / Leave is saved with
/// their own user id.
abstract class CommunityService {
  /// All communities as seen by [userId] (which ones they joined or asked
  /// to join). A new list arrives every time a community changes, for
  /// example when someone joins on another phone.
  Stream<List<Community>> watchCommunities({required String userId});

  /// Adds [userId] to the members ([member] true) or removes them, and
  /// updates the member count. Adding also clears a join request.
  Future<void> setMember(String communityId, String userId, bool member);

  /// Sends a join request for a private community, or takes it back.
  Future<void> setRequested(String communityId, String userId, bool requested);

  /// Gives a member the admin role, or takes it away.
  Future<void> setAdmin(String communityId, String userId, bool admin);

  /// The events of the official clubs, as seen by [userId] (whether they
  /// are going). Updates live like the communities.
  Stream<List<ClubEvent>> watchEvents({required String userId});

  /// A new, unused id for an event.
  String newEventId();

  /// Saves a new event; [creatorId] is the club admin who made it.
  Future<void> addEvent(ClubEvent event, {required String creatorId});

  /// Adds [userId] to the people going to the event, or removes them.
  Future<void> setGoing(String eventId, String userId, bool going);

  /// A new, unused id for a community, so it can be shown before it is
  /// saved.
  String newCommunityId();

  /// Saves a community a user created. [creatorId] is its first member
  /// and admin. New communities are listed after the existing ones.
  Future<void> createCommunity(
    Community community, {
    required String creatorId,
  });

  /// An app moderator deletes the community. Its posts are deleted
  /// separately (see `AppState.deleteCommunity`).
  Future<void> deleteCommunity(String communityId);
}

/// [CommunityService] backed by Cloud Firestore.
class FirestoreCommunityService implements CommunityService {
  FirestoreCommunityService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _communities =>
      _db.collection('communities');

  @override
  Stream<List<Community>> watchCommunities({required String userId}) {
    return _communities
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
              snapshot.docs.toList()..sort(_byPosition);
          return <Community>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in docs)
              Community.fromMap(doc.id, doc.data(), currentUserId: userId),
          ];
        })
        .handleError((Object error) => throw _wrap(error));
  }

  @override
  Future<void> setMember(String communityId, String userId, bool member) {
    return _update(communityId, <String, Object?>{
      'memberIds': member
          ? FieldValue.arrayUnion(<String>[userId])
          : FieldValue.arrayRemove(<String>[userId]),
      if (member) 'requestIds': FieldValue.arrayRemove(<String>[userId]),
      'memberCount': FieldValue.increment(member ? 1 : -1),
    });
  }

  @override
  Future<void> setRequested(String communityId, String userId, bool requested) {
    return _update(communityId, <String, Object?>{
      'requestIds': requested
          ? FieldValue.arrayUnion(<String>[userId])
          : FieldValue.arrayRemove(<String>[userId]),
    });
  }

  @override
  Future<void> setAdmin(String communityId, String userId, bool admin) {
    return _update(communityId, <String, Object?>{
      'adminIds': admin
          ? FieldValue.arrayUnion(<String>[userId])
          : FieldValue.arrayRemove(<String>[userId]),
    });
  }

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');

  @override
  Stream<List<ClubEvent>> watchEvents({required String userId}) {
    return _events
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          return <ClubEvent>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs)
              ClubEvent.fromMap(
                doc.id,
                _withDates(doc.data()),
                currentUserId: userId,
              ),
          ];
        })
        .handleError((Object error) => throw _wrap(error));
  }

  @override
  String newEventId() => _events.doc().id;

  @override
  Future<void> addEvent(ClubEvent event, {required String creatorId}) async {
    try {
      await _events.doc(event.id).set(<String, dynamic>{
        ...event.toMap(),
        'createdBy': creatorId,
        'goingIds': <String>[],
      });
    } catch (error) {
      throw _wrap(error);
    }
  }

  @override
  Future<void> setGoing(String eventId, String userId, bool going) async {
    try {
      await _events.doc(eventId).update(<String, Object?>{
        'goingIds': going
            ? FieldValue.arrayUnion(<String>[userId])
            : FieldValue.arrayRemove(<String>[userId]),
      });
    } catch (error) {
      throw _wrap(error);
    }
  }

  /// Firestore returns dates as Timestamps; the models expect DateTime.
  static Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    return <String, dynamic>{
      for (final MapEntry<String, dynamic> entry in data.entries)
        entry.key: switch (entry.value) {
          final Timestamp time => time.toDate(),
          final Object? other => other,
        },
    };
  }

  @override
  String newCommunityId() => _communities.doc().id;

  @override
  Future<void> createCommunity(
    Community community, {
    required String creatorId,
  }) async {
    try {
      await _communities.doc(community.id).set(<String, dynamic>{
        ...community.toMap(userId: creatorId),
        'createdBy': creatorId,
        'createdAt': FieldValue.serverTimestamp(),
        // After the starting communities (0, 1, 2, ...), oldest first.
        'position': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (error) {
      throw _wrap(error);
    }
  }

  @override
  Future<void> deleteCommunity(String communityId) async {
    try {
      await _communities.doc(communityId).delete();
    } catch (error) {
      throw _wrap(error);
    }
  }

  Future<void> _update(String communityId, Map<String, Object?> changes) async {
    try {
      await _communities.doc(communityId).update(changes);
    } catch (error) {
      throw _wrap(error);
    }
  }

  /// Keeps the order the communities were added in.
  static int _byPosition(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final Object? pa = a.data()['position'];
    final Object? pb = b.data()['position'];
    final int ia = pa is num ? pa.toInt() : 1 << 30;
    final int ib = pb is num ? pb.toInt() : 1 << 30;
    return ia != ib ? ia.compareTo(ib) : a.id.compareTo(b.id);
  }

  static CommunityException _wrap(Object error) {
    if (error is CommunityException) return error;
    if (error is FirebaseException) {
      return CommunityException(messageFor(error.code));
    }
    return const CommunityException('Something went wrong. Please try again.');
  }

  /// Turns a Firestore error code into a short message for the user.
  static String messageFor(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You are not allowed to do that. Try logging in again.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'No connection. Check your internet and try again.';
      case 'not-found':
        return 'This community no longer exists.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
