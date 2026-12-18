import 'firestore_fields.dart';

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

  /// The notification as a map for Firestore (`notifications/{id}`).
  /// [recipientId] is the user who gets it.
  Map<String, dynamic> toMap({required String recipientId}) {
    return <String, dynamic>{
      'recipientId': recipientId,
      'type': type.name,
      'actorId': actorId,
      'createdAt': createdAt,
      'postId': postId,
      'commentId': commentId,
      'communityId': communityId,
      'eventId': eventId,
      'isRead': isRead,
    };
  }

  /// Builds a notification from a Firestore map, or returns null when the
  /// type is unknown (e.g. saved by a newer version of the app).
  static AppNotification? fromMap(String id, Map<String, dynamic>? map) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final NotificationType? type = NotificationType.values
        .asNameMap()[data['type']];
    if (type == null) return null;
    String? optional(String key) {
      final String value = readString(data[key]);
      return value.isEmpty ? null : value;
    }

    return AppNotification(
      id: id,
      type: type,
      actorId: readString(data['actorId']),
      createdAt: readDate(data['createdAt']),
      postId: optional('postId'),
      commentId: optional('commentId'),
      communityId: optional('communityId'),
      eventId: optional('eventId'),
      isRead: data['isRead'] == true,
    );
  }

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
