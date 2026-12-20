import 'dart:async';

import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/models/report_record.dart';
import 'package:sutory/services/post_service.dart';

/// [PostService] for tests that keeps the documents in maps, shaped the
/// same way as in Firestore. Every change is sent to the listeners, like
/// Firestore snapshots.
class FakePostService implements PostService {
  /// `posts/{id}` documents.
  final Map<String, Map<String, dynamic>> posts =
      <String, Map<String, dynamic>>{};

  /// `comments/{id}` documents.
  final Map<String, Map<String, dynamic>> comments =
      <String, Map<String, dynamic>>{};

  /// `notifications/{id}` documents.
  final Map<String, Map<String, dynamic>> notifications =
      <String, Map<String, dynamic>>{};

  /// `reports/{postId_reporterId}` documents.
  final Map<String, Map<String, dynamic>> reports =
      <String, Map<String, dynamic>>{};

  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  @override
  Future<void> reportPost({
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
    String details = '',
  }) async {
    reports['${postId}_$reporterId'] = <String, dynamic>{
      'postId': postId,
      'authorId': authorId,
      'reporterId': reporterId,
      'reason': reason,
      'details': details,
    };
    _setReport(posts[postId], reporterId, reason);
  }

  @override
  Future<void> reportComment({
    required String commentId,
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
  }) async {
    reports['${commentId}_$reporterId'] = <String, dynamic>{
      'postId': postId,
      'commentId': commentId,
      'authorId': authorId,
      'reporterId': reporterId,
      'reason': reason,
    };
    _setReport(comments[commentId], reporterId, reason);
  }

  @override
  Future<void> clearPostReports(String postId) async {
    posts[postId]?.remove('reports');
    _changes.add(null);
  }

  @override
  Future<void> clearCommentReports(String commentId) async {
    comments[commentId]?.remove('reports');
    _changes.add(null);
  }

  /// Users in `config/moderators`.
  final Set<String> moderators = <String>{};

  @override
  Future<bool> isModerator(String userId) async =>
      moderators.contains(userId);

  @override
  Stream<List<ReportRecord>> watchReports() async* {
    yield _reportList();
    yield* _changes.stream.map((void _) => _reportList());
  }

  @override
  Future<void> deleteReports(List<String> reportIds) async {
    reportIds.forEach(reports.remove);
    _changes.add(null);
  }

  List<ReportRecord> _reportList() => <ReportRecord>[
    for (final MapEntry<String, Map<String, dynamic>> doc in reports.entries)
      ReportRecord.fromMap(doc.key, doc.value),
  ];

  void _setReport(Map<String, dynamic>? doc, String userId, String reason) {
    if (doc == null) return;
    doc['reports'] = <String, dynamic>{
      ...?(doc['reports'] as Map<String, dynamic>?),
      userId: reason,
    };
    _changes.add(null);
  }

  @override
  Stream<List<Post>> watchPosts({required String userId}) async* {
    yield _postList(userId);
    yield* _changes.stream.map((void _) => _postList(userId));
  }

  @override
  Stream<List<Comment>> watchComments({required String userId}) async* {
    yield _commentList(userId);
    yield* _changes.stream.map((void _) => _commentList(userId));
  }

  @override
  String newPostId() => 'fs_post_${_nextId++}';

  @override
  String newCommentId() => 'fs_comment_${_nextId++}';

  @override
  Future<void> savePost(Post post) async {
    posts[post.id] = <String, dynamic>{...?posts[post.id], ...post.toMap()};
    _changes.add(null);
  }

  @override
  Future<void> deletePost(String postId) async {
    posts.remove(postId);
    comments.removeWhere(
      (String id, Map<String, dynamic> doc) => doc['postId'] == postId,
    );
    _changes.add(null);
  }

  @override
  Future<void> votePost(String postId, String userId, int vote) async {
    _setField(posts[postId]!, 'votes', userId, vote == 0 ? null : vote);
  }

  @override
  Future<void> votePoll(String postId, String userId, int? choice) async {
    _setField(posts[postId]!, 'pollVotes', userId, choice);
  }

  @override
  Future<void> saveComment(Comment comment) async {
    comments[comment.id] = <String, dynamic>{
      ...?comments[comment.id],
      ...comment.toMap(),
    };
    _changes.add(null);
  }

  @override
  Future<void> deleteComments(List<String> commentIds) async {
    commentIds.forEach(comments.remove);
    _changes.add(null);
  }

  @override
  Future<void> voteComment(String commentId, String userId, int vote) async {
    _setField(comments[commentId]!, 'votes', userId, vote == 0 ? null : vote);
  }

  @override
  Stream<List<AppNotification>> watchNotifications({
    required String userId,
  }) async* {
    yield _notificationList(userId);
    yield* _changes.stream.map((void _) => _notificationList(userId));
  }

  @override
  Future<void> sendNotification(
    String recipientId,
    AppNotification notification,
  ) async {
    notifications[notification.id] = notification.toMap(
      recipientId: recipientId,
    );
    _changes.add(null);
  }

  @override
  Future<void> markNotificationsRead(List<String> notificationIds) async {
    for (final String id in notificationIds) {
      notifications[id]?['isRead'] = true;
    }
    _changes.add(null);
  }

  /// Sets `field.userId` in the document, or removes it for null.
  void _setField(
    Map<String, dynamic> doc,
    String field,
    String userId,
    int? value,
  ) {
    final Map<String, dynamic> map = <String, dynamic>{
      ...?(doc[field] as Map<String, dynamic>?),
    };
    if (value == null) {
      map.remove(userId);
    } else {
      map[userId] = value;
    }
    doc[field] = map;
    _changes.add(null);
  }

  List<Post> _postList(String userId) => <Post>[
    for (final MapEntry<String, Map<String, dynamic>> doc in posts.entries)
      Post.fromMap(doc.key, doc.value, currentUserId: userId),
  ];

  List<AppNotification> _notificationList(String userId) => <AppNotification>[
    for (final MapEntry<String, Map<String, dynamic>> doc
        in notifications.entries)
      if (doc.value['recipientId'] == userId)
        if (AppNotification.fromMap(doc.key, doc.value)
            case final AppNotification notification)
          notification,
  ];

  List<Comment> _commentList(String userId) => <Comment>[
    for (final MapEntry<String, Map<String, dynamic>> doc in comments.entries)
      Comment.fromMap(doc.key, doc.value, currentUserId: userId),
  ];
}
