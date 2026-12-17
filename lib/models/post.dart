import 'firestore_fields.dart';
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

  /// The post as a map for Firestore (`posts/{id}`). The id is the
  /// document id, so it is not stored inside the map. Votes are not in
  /// here: every user's vote is saved on its own under `votes.{userId}`
  /// (and poll choices under `pollVotes.{userId}`), so two people voting
  /// at the same time do not overwrite each other.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'communityId': communityId,
      'authorId': authorId,
      'title': title,
      'content': content,
      'createdAt': createdAt,
      'imageUrl': imageUrl,
      'tag': tag?.name,
      'isSolved': isSolved,
      'isPinned': isPinned,
      if (poll != null) 'pollOptions': poll!.options,
    };
  }

  /// Builds a post from a Firestore map. [currentUserId] decides which
  /// vote is [userVote]; the other votes are added up in [votes].
  factory Post.fromMap(
    String id,
    Map<String, dynamic>? map, {
    String? currentUserId,
  }) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final ({int others, int mine}) votes = splitVotes(
      readVotes(data['votes']),
      currentUserId,
    );
    final List<String> pollOptions = readStrings(data['pollOptions']);
    final String imageUrl = readString(data['imageUrl']);
    return Post(
      id: id,
      communityId: readString(data['communityId']),
      authorId: readString(data['authorId']),
      title: readString(data['title']),
      content: readString(data['content']),
      createdAt: readDate(data['createdAt']),
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
      votes: votes.others,
      userVote: votes.mine,
      tag: PostTag.values.asNameMap()[data['tag']],
      isSolved: data['isSolved'] == true,
      isPinned: data['isPinned'] == true,
      poll: pollOptions.length < Poll.minOptions
          ? null
          : Poll.fromChoices(
              pollOptions,
              readVotes(data['pollVotes']),
              currentUserId: currentUserId,
            ),
    );
  }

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
