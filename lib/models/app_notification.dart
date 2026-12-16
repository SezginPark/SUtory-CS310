/// What happened. Decides the icon and the text of a notification, and
/// later which switch in the notification settings turns it off.
enum NotificationType {
  /// Someone commented on the user's post.
  comment,

  /// Someone replied to the user's comment.
  reply,

  /// People upvoted the user's post.
  upvote,

  /// A club the user is in added an event.
  event,

  /// An admin pinned a post in a club the user is in.
  pinned,
}

/// One entry on the Notifications page.
///
/// It only stores ids. The text is built from the post, comment or event
/// it points to, so it always shows their latest version.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.actorId,
    required this.createdAt,
    this.postId,
    this.commentId,
    this.communityId,
    this.eventId,
    this.isRead = false,
  });

  final String id;
  final NotificationType type;

  /// The user who did it, e.g. who wrote the reply.
  final String actorId;
  final DateTime createdAt;

  final String? postId;
  final String? commentId;
  final String? communityId;
  final String? eventId;

  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      actorId: actorId,
      createdAt: createdAt,
      postId: postId,
      commentId: commentId,
      communityId: communityId,
      eventId: eventId,
      isRead: isRead ?? this.isRead,
    );
  }
}
