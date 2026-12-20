import 'dart:async';

import 'package:sutory/models/community.dart';
import 'package:sutory/services/community_service.dart';

/// [CommunityService] for tests that keeps the `communities/{id}` documents
/// in a map, shaped the same way as in Firestore. Every change is sent to
/// the listeners, like Firestore snapshots.
class FakeCommunityService implements CommunityService {
  /// `communities/{id}` documents, in the order they were added.
  final Map<String, Map<String, dynamic>> docs =
      <String, Map<String, dynamic>>{};

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// When set, the next write fails with this message.
  String? failNextWrite;

  /// When set, loading fails with this message.
  String? failLoading;

  /// How many times [seedIfEmpty] added communities.
  int seedCount = 0;

  /// Members of a community as stored, the current user included.
  List<String> membersOf(String id) => _list(id, 'memberIds');
  List<String> requestsOf(String id) => _list(id, 'requestIds');
  List<String> adminsOf(String id) => _list(id, 'adminIds');
  int memberCountOf(String id) => docs[id]!['memberCount'] as int;

  List<String> _list(String id, String field) =>
      List<String>.of(docs[id]![field] as List<String>);

  @override
  Stream<List<Community>> watchCommunities({required String userId}) async* {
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
  Future<bool> seedIfEmpty(List<Community> communities) async {
    final String? failure = failLoading;
    if (failure != null) throw CommunityException(failure);
    if (docs.isNotEmpty) return false;
    seedCount++;
    for (final Community community in communities) {
      docs[community.id] = community.toMap();
    }
    _changes.add(null);
    return true;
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
