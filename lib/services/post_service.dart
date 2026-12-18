import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/comment.dart';
import '../models/post.dart';

/// Reads and writes posts, comments and votes. The app uses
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
}

/// [PostService] backed by Cloud Firestore. Posts are in the `posts`
/// collection and comments in the `comments` collection; a comment points
/// to its post with `postId`.
class FirestorePostService implements PostService {
  FirestorePostService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  CollectionReference<Map<String, dynamic>> get _comments =>
      _db.collection('comments');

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
