import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../models/report_record.dart';

/// Reads and writes posts, comments, votes and notifications. The app uses
/// [FirestorePostService]; tests use a fake that keeps everything in memory.
///
/// Every vote is saved under the voter's id (`votes.{userId}`), so two
/// people voting at the same time do not overwrite each other.
abstract class PostService {
  /// All posts, sent again every time one of them changes. [userId] is the
  /// signed-in user, whose vote becomes `userVote` on each post.
  Stream<List<Post>> watchPosts({required String userId});

  /// All comments, sent again every time one of them changes.
  Stream<List<Comment>> watchComments({required String userId});

  /// A new, unused id for a post, so the post can be shown on the screen
  /// before it is saved.
  String newPostId();

  /// A new, unused id for a comment.
  String newCommentId();

  /// Creates the post or saves the edited version. Votes are not changed.
  Future<void> savePost(Post post);

  /// Deletes the post and all of its comments.
  Future<void> deletePost(String postId);

  /// Saves the user's vote on a post: 1, -1, or 0 to take it back.
  Future<void> votePost(String postId, String userId, int vote);

  /// Saves the option the user picked in the post's poll, or takes the
  /// vote back when [choice] is null.
  Future<void> votePoll(String postId, String userId, int? choice);

  /// Creates the comment or saves the edited version.
  Future<void> saveComment(Comment comment);

  /// Deletes these comments (a comment together with its replies).
  Future<void> deleteComments(List<String> commentIds);

  /// Saves the user's vote on a comment: 1, -1, or 0 to take it back.
  Future<void> voteComment(String commentId, String userId, int vote);

  /// Notifications sent to [userId], sent again every time one changes.
  Stream<List<AppNotification>> watchNotifications({required String userId});

  /// Saves a notification for [recipientId]. Saving one with an id that is
  /// already used replaces it, so the same upvote is not counted twice.
  Future<void> sendNotification(
    String recipientId,
    AppNotification notification,
  );

  /// Marks these notifications as read.
  Future<void> markNotificationsRead(List<String> notificationIds);

  /// Reports a post: the report with its details is saved in `reports`
  /// for the moderators (only they can read it, see firestore.rules), and
  /// `reports.{reporterId}` on the post counts it, so a post reported by
  /// enough users is hidden.
  Future<void> reportPost({
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
    String details = '',
  });

  /// Reports a comment, like [reportPost].
  Future<void> reportComment({
    required String commentId,
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
  });

  /// A community admin keeps a reported post: its reports are cleared.
  Future<void> clearPostReports(String postId);

  /// A community admin keeps a reported comment.
  Future<void> clearCommentReports(String commentId);

  /// Whether [userId] is an app moderator: listed in `config/moderators`,
  /// which only the project owners change, in the Firebase console.
  Future<bool> isModerator(String userId);

  /// Every report, newest first, for the Moderation page. Only moderators
  /// can read them.
  Stream<List<ReportRecord>> watchReports();

  /// A moderator closes these reports (after removing the content, or
  /// because nothing is wrong).
  Future<void> deleteReports(List<String> reportIds);
}

/// [PostService] backed by Cloud Firestore. Posts are in the `posts`
/// collection and comments in the `comments` collection; a comment points
/// to its post with `postId`. Notifications are in `notifications`, with
/// the id of the user who gets them in `recipientId`.
class FirestorePostService implements PostService {
  FirestorePostService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  CollectionReference<Map<String, dynamic>> get _comments =>
      _db.collection('comments');

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  @override
  Stream<List<Post>> watchPosts({required String userId}) {
    return _posts.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) => <Post>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          Post.fromMap(doc.id, _withDates(doc.data()), currentUserId: userId),
      ],
    );
  }

  @override
  Stream<List<Comment>> watchComments({required String userId}) {
    return _comments.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) => <Comment>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          Comment.fromMap(
            doc.id,
            _withDates(doc.data()),
            currentUserId: userId,
          ),
      ],
    );
  }

  @override
  String newPostId() => _posts.doc().id;

  @override
  String newCommentId() => _comments.doc().id;

  @override
  Future<void> savePost(Post post) {
    return _posts.doc(post.id).set(post.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deletePost(String postId) async {
    final QuerySnapshot<Map<String, dynamic>> comments = await _comments
        .where('postId', isEqualTo: postId)
        .get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in comments.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_posts.doc(postId));
    await batch.commit();
  }

  @override
  Future<void> votePost(String postId, String userId, int vote) {
    return _posts.doc(postId).update(<String, Object?>{
      'votes.$userId': vote == 0 ? FieldValue.delete() : vote,
    });
  }

  @override
  Future<void> votePoll(String postId, String userId, int? choice) {
    return _posts.doc(postId).update(<String, Object?>{
      'pollVotes.$userId': choice ?? FieldValue.delete(),
    });
  }

  @override
  Future<void> saveComment(Comment comment) {
    return _comments
        .doc(comment.id)
        .set(comment.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteComments(List<String> commentIds) async {
    final WriteBatch batch = _db.batch();
    for (final String id in commentIds) {
      batch.delete(_comments.doc(id));
    }
    await batch.commit();
  }

  @override
  Future<void> voteComment(String commentId, String userId, int vote) {
    return _comments.doc(commentId).update(<String, Object?>{
      'votes.$userId': vote == 0 ? FieldValue.delete() : vote,
    });
  }

  @override
  Stream<List<AppNotification>> watchNotifications({required String userId}) {
    return _notifications
        .where('recipientId', isEqualTo: userId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => <AppNotification>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs)
              if (AppNotification.fromMap(doc.id, _withDates(doc.data()))
                  case final AppNotification notification)
                notification,
          ],
        );
  }

  @override
  Future<void> sendNotification(
    String recipientId,
    AppNotification notification,
  ) {
    return _notifications
        .doc(notification.id)
        .set(notification.toMap(recipientId: recipientId));
  }

  @override
  Future<void> markNotificationsRead(List<String> notificationIds) async {
    final WriteBatch batch = _db.batch();
    for (final String id in notificationIds) {
      batch.update(_notifications.doc(id), <String, Object?>{'isRead': true});
    }
    await batch.commit();
  }

  @override
  Future<void> reportPost({
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
    String details = '',
  }) {
    // One report per user and post: reporting again replaces it.
    final WriteBatch batch = _db.batch();
    final DocumentReference<Map<String, dynamic>> report = _db
        .collection('reports')
        .doc('${postId}_$reporterId');
    batch.set(report, <String, Object?>{
      'postId': postId,
      'authorId': authorId,
      'reporterId': reporterId,
      'reason': reason,
      'details': details,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_posts.doc(postId), <String, Object?>{
      'reports.$reporterId': reason,
    });
    return batch.commit();
  }

  @override
  Future<void> reportComment({
    required String commentId,
    required String postId,
    required String authorId,
    required String reporterId,
    required String reason,
  }) {
    final WriteBatch batch = _db.batch();
    final DocumentReference<Map<String, dynamic>> report = _db
        .collection('reports')
        .doc('${commentId}_$reporterId');
    batch.set(report, <String, Object?>{
      'postId': postId,
      'commentId': commentId,
      'authorId': authorId,
      'reporterId': reporterId,
      'reason': reason,
      'details': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_comments.doc(commentId), <String, Object?>{
      'reports.$reporterId': reason,
    });
    return batch.commit();
  }

  @override
  Future<void> clearPostReports(String postId) {
    return _posts.doc(postId).update(<String, Object?>{
      'reports': FieldValue.delete(),
    });
  }

  @override
  Future<void> clearCommentReports(String commentId) {
    return _comments.doc(commentId).update(<String, Object?>{
      'reports': FieldValue.delete(),
    });
  }

  @override
  Future<bool> isModerator(String userId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _db
          .collection('config')
          .doc('moderators')
          .get();
      final Object? ids = doc.data()?['uids'];
      return ids is List && ids.contains(userId);
    } on FirebaseException {
      // Only moderators may read the list; everyone else is refused.
      return false;
    }
  }

  @override
  Stream<List<ReportRecord>> watchReports() {
    return _db
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => <ReportRecord>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs)
              ReportRecord.fromMap(doc.id, _withDates(doc.data())),
          ],
        );
  }

  @override
  Future<void> deleteReports(List<String> reportIds) async {
    final WriteBatch batch = _db.batch();
    for (final String id in reportIds) {
      batch.delete(_db.collection('reports').doc(id));
    }
    await batch.commit();
  }

  /// Firestore returns dates as Timestamps; the models expect DateTime.
  static Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    return <String, dynamic>{
      for (final MapEntry<String, dynamic> entry in data.entries)
        entry.key: switch (entry.value) {
          final Timestamp time => time.toDate(),
          final Object? value => value,
        },
    };
  }
}
