import 'firestore_fields.dart';
import 'post.dart';

/// A comment under a post. A comment with a [parentId] is a reply and is
/// shown indented under its parent comment.
class Comment {
  const Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.content,
    required this.createdAt,
    this.parentId,
    this.votes = 0,
    this.userVote = 0,
    this.editedAt,
    this.reportCount = 0,
    this.reportedByMe = false,
  });

  final String id;
  final String postId;
  final String authorId;
  final String content;
  final DateTime createdAt;

  /// Id of the comment this one replies to, or null for a top-level comment.
  final String? parentId;

  /// Votes from other users (placeholder data).
  final int votes;

  /// The current user's vote: 1 = upvote, -1 = downvote, 0 = no vote.
  final int userVote;

  /// When the author last edited the comment, or null if it was never edited.
  final DateTime? editedAt;

  /// How many users reported the comment (`reports.{userId}`).
  final int reportCount;

  /// Whether the current user reported the comment. It is hidden for them.
  final bool reportedByMe;

  /// Hidden from everyone except its author and the community admins
  /// (see `Post.hideAfterReports`).
  bool get isHiddenByReports => reportCount >= Post.hideAfterReports;

  /// The comment as a map for Firestore (`comments/{id}`). The id is the
  /// document id. Like posts, every user's vote is saved on its own under
  /// `votes.{userId}`, so votes are not in here.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'postId': postId,
      'authorId': authorId,
      'content': content,
      'createdAt': createdAt,
      'parentId': parentId,
      'editedAt': editedAt,
    };
  }

  /// Builds a comment from a Firestore map. [currentUserId] decides which
  /// vote is [userVote]; the other votes are added up in [votes].
  factory Comment.fromMap(
    String id,
    Map<String, dynamic>? map, {
    String? currentUserId,
  }) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final ({int others, int mine}) votes = splitVotes(
      readVotes(data['votes']),
      currentUserId,
    );
    final String parentId = readString(data['parentId']);
    final Set<String> reporters = readReporters(data['reports']);
    return Comment(
      id: id,
      postId: readString(data['postId']),
      authorId: readString(data['authorId']),
      content: readString(data['content']),
      createdAt: readDate(data['createdAt']),
      parentId: parentId.isEmpty ? null : parentId,
      votes: votes.others,
      userVote: votes.mine,
      editedAt: readOptionalDate(data['editedAt']),
      reportCount: reporters.length,
      reportedByMe: currentUserId != null && reporters.contains(currentUserId),
    );
  }

  int get score => votes + userVote;

  bool get isReply => parentId != null;

  bool get isEdited => editedAt != null;

  Comment copyWith({
    int? userVote,
    String? content,
    DateTime? editedAt,
    int? reportCount,
    bool? reportedByMe,
  }) {
    return Comment(
      id: id,
      postId: postId,
      authorId: authorId,
      content: content ?? this.content,
      createdAt: createdAt,
      parentId: parentId,
      votes: votes,
      userVote: userVote ?? this.userVote,
      editedAt: editedAt ?? this.editedAt,
      reportCount: reportCount ?? this.reportCount,
      reportedByMe: reportedByMe ?? this.reportedByMe,
    );
  }
}
