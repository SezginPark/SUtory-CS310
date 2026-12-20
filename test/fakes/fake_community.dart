import 'dart:async';

import 'package:sutory/models/club_event.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/services/community_service.dart';

import 'sample_data.dart';

/// [CommunityService] for tests that keeps the `communities/{id}` and
/// `events/{id}` documents in maps, shaped the same way as in Firestore.
/// Every change is sent to the listeners, like Firestore snapshots.
///
/// Unless [empty] is set, the database holds the sample communities and
/// club events as soon as the first user looks at it, and that user runs
/// the clubs the sample user runs (like a database filled by the seed
/// script, where the first account became the admin).
class FakeCommunityService implements CommunityService {
  FakeCommunityService({this.empty = false});

  /// When true the database has no communities or events.
  final bool empty;
  bool _filled = false;

  /// `events/{id}` documents.
  final Map<String, Map<String, dynamic>> eventDocs =
      <String, Map<String, dynamic>>{};

  /// Who is going to an event, as stored.
  List<String> goingTo(String eventId) =>
      List<String>.of(eventDocs[eventId]!['goingIds'] as List<String>);

  void _fill(String userId) {
    if (_filled) return;
    _filled = true;
    if (empty || docs.isNotEmpty) return;
    String swap(String id) => id == SampleData.currentUserId ? userId : id;
    for (final Community community in SampleData.communities()) {
      docs[community.id] = <String, dynamic>{
        ...community.toMap(),
        'adminIds': <String>[
          for (final String id in community.adminIds) swap(id),
        ],
        'memberIds': <String>[
          for (final String id in community.memberIds) swap(id),
          if (community.isAdmin(SampleData.currentUserId) &&
              !community.memberIds.contains(SampleData.currentUserId))
            userId,
        ],
        'requestIds': <String>[
          for (final String id in community.requestIds) swap(id),
        ],
      };
    }
    for (final ClubEvent event in SampleData.events(DateTime.now())) {
      eventDocs[event.id] = <String, dynamic>{
        ...event.toMap(),
        // Made-up people, so the counts match the sample data.
        'goingIds': <String>[
          for (int i = 0; i < event.goingCount; i++) 'fan_${event.id}_$i',
        ],
      };
    }
  }

  /// `communities/{id}` documents, in the order they were added.
  final Map<String, Map<String, dynamic>> docs =
      <String, Map<String, dynamic>>{};

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// When set, the next write fails with this message.
  String? failNextWrite;

  /// When set, loading fails with this message.
  String? failLoading;

  /// Members of a community as stored, the current user included.
  List<String> membersOf(String id) => _list(id, 'memberIds');
  List<String> requestsOf(String id) => _list(id, 'requestIds');
  List<String> adminsOf(String id) => _list(id, 'adminIds');
  int memberCountOf(String id) => docs[id]!['memberCount'] as int;

  List<String> _list(String id, String field) =>
      List<String>.of(docs[id]![field] as List<String>);

  @override
  Stream<List<Community>> watchCommunities({required String userId}) async* {
    _fill(userId);
    yield _read(userId);
    yield* _changes.stream.map((void _) => _read(userId));
  }

  List<Community> _read(String userId) {
    final String? failure = failLoading;
    if (failure != null) throw CommunityException(failure);
    return <Community>[
      for (final MapEntry<String, Map<String, dynamic>> doc in docs.entries)
        Community.fromMap(doc.key, doc.value, currentUserId: userId),
    ];
  }

  @override
  Stream<List<ClubEvent>> watchEvents({required String userId}) async* {
    _fill(userId);
    yield _readEvents(userId);
    yield* _changes.stream.map((void _) => _readEvents(userId));
  }

  List<ClubEvent> _readEvents(String userId) {
    final String? failure = failLoading;
    if (failure != null) throw CommunityException(failure);
    return <ClubEvent>[
      for (final MapEntry<String, Map<String, dynamic>> doc
          in eventDocs.entries)
        ClubEvent.fromMap(doc.key, doc.value, currentUserId: userId),
    ];
  }

  int _nextEventId = 1;

  @override
  String newEventId() => 'fs_event_${_nextEventId++}';

  @override
  Future<void> addEvent(ClubEvent event, {required String creatorId}) async {
    eventDocs[event.id] = <String, dynamic>{
      ...event.toMap(),
      'createdBy': creatorId,
      'goingIds': <String>[],
    };
    _changes.add(null);
  }

  @override
  Future<void> setGoing(String eventId, String userId, bool going) async {
    final Map<String, dynamic>? doc = eventDocs[eventId];
    if (doc == null) return;
    final List<String> ids = goingTo(eventId)..remove(userId);
    if (going) ids.add(userId);
    doc['goingIds'] = ids;
    _changes.add(null);
  }

  @override
  Future<void> setMember(String communityId, String userId, bool member) {
    return _write(communityId, (Map<String, dynamic> doc) {
      final List<String> members = _list(communityId, 'memberIds');
      if (member) {
        if (!members.contains(userId)) members.add(userId);
        doc['requestIds'] = _list(communityId, 'requestIds')..remove(userId);
      } else {
        members.remove(userId);
      }
      doc['memberIds'] = members;
      doc['memberCount'] = (doc['memberCount'] as int) + (member ? 1 : -1);
    });
  }

  @override
  Future<void> setRequested(String communityId, String userId, bool requested) {
    return _write(communityId, (Map<String, dynamic> doc) {
      final List<String> requests = _list(communityId, 'requestIds')
        ..remove(userId);
      if (requested) requests.add(userId);
      doc['requestIds'] = requests;
    });
  }

  @override
  Future<void> setAdmin(String communityId, String userId, bool admin) {
    return _write(communityId, (Map<String, dynamic> doc) {
      final List<String> admins = _list(communityId, 'adminIds')
        ..remove(userId);
      if (admin) admins.add(userId);
      doc['adminIds'] = admins;
    });
  }

  int _nextId = 1;

  @override
  String newCommunityId() => 'fs_community_${_nextId++}';

  @override
  Future<void> createCommunity(
    Community community, {
    required String creatorId,
  }) async {
    final String? failure = failNextWrite;
    if (failure != null) {
      failNextWrite = null;
      throw CommunityException(failure);
    }
    docs[community.id] = <String, dynamic>{
      ...community.toMap(userId: creatorId),
      'createdBy': creatorId,
    };
    _changes.add(null);
  }

  @override
  Future<void> deleteCommunity(String communityId) async {
    docs.remove(communityId);
    _changes.add(null);
  }

  Future<void> _write(
    String communityId,
    void Function(Map<String, dynamic> doc) change,
  ) async {
    final String? failure = failNextWrite;
    if (failure != null) {
      failNextWrite = null;
      throw CommunityException(failure);
    }
    final Map<String, dynamic>? doc = docs[communityId];
    if (doc == null) {
      throw const CommunityException('This community no longer exists.');
    }
    change(doc);
    _changes.add(null);
  }
}
