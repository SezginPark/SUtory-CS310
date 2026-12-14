import 'poll.dart';
import 'post_tag.dart';

/// A post inside a community.
class Post {
  const Post({
    required this.id,
    required this.communityId,
    required this.authorId,
    required this.title,
    required this.content,
    required this.createdAt,
    this.imageUrl,
    this.votes = 0,
    this.userVote = 0,
    this.tag,
    this.isSolved = false,
    this.poll,
    this.isPinned = false,
  });

  final String id;
  final String communityId;
  final String authorId;
  final String title;
  final String content;
  final DateTime createdAt;

  /// Optional image attached to the post (loaded from the network).
  final String? imageUrl;

  /// Votes from other users (placeholder data).
  final int votes;

  /// The current user's vote: 1 = upvote, -1 = downvote, 0 = no vote.
  final int userVote;

  /// Optional label such as Question or For sale.
  final PostTag? tag;

  /// Set by the author when the question is answered, the item is sold or
  /// the lost item is found. Only used when the [tag] can be solved.
  final bool isSolved;

  /// Optional poll shown under the content.
  final Poll? poll;

  /// Pinned by an admin, so it stays on top of the community page.
  final bool isPinned;

  /// Number shown between the vote arrows.
  int get score => votes + userVote;

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// Whether the post shows its "Solved" / "Sold" / "Found" badge.
  bool get showsSolved => isSolved && (tag?.canBeSolved ?? false);

  /// Returns a copy with some fields replaced. Pass [removeImage] or
  /// [removeTag] to clear those fields, because `null` means "keep the
  /// current one".
  Post copyWith({
    String? communityId,
    String? title,
    String? content,
    String? imageUrl,
    bool removeImage = false,
    int? userVote,
    PostTag? tag,
    bool removeTag = false,
    bool? isSolved,
    Poll? poll,
    bool? isPinned,
  }) {
    return Post(
      id: id,
      communityId: communityId ?? this.communityId,
      authorId: authorId,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt,
      imageUrl: removeImage ? null : (imageUrl ?? this.imageUrl),
      votes: votes,
      userVote: userVote ?? this.userVote,
      tag: removeTag ? null : (tag ?? this.tag),
      isSolved: isSolved ?? this.isSolved,
      poll: poll ?? this.poll,
      isPinned: isPinned ?? this.isPinned,
    );
  }
}
