import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/club_event.dart';
import '../models/comment.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'user_avatar.dart';

/// One row on the Notifications page: the avatar of who did it with a
/// small icon for what happened, the text with how long ago it was, and a
/// quote of the comment, post or event below. Unread rows are tinted and
/// end with a dot.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppPalette p = context.palette;
    final AppUser actor = state.userById(notification.actorId);
    final _Message message = _Message.of(notification, state);
    final bool unread = !notification.isRead;
    final Color background = unread
        ? Color.alphaBlend(p.accentSoft.withValues(alpha: 0.7), p.background)
        : p.background;

    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _AvatarWithIcon(
                name: actor.username,
                type: notification.type,
                ringColor: background,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: '@${actor.username}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(text: message.action),
                          TextSpan(
                            text:
                                '  ${Formatters.timeAgo(notification.createdAt)}',
                            style: TextStyle(color: p.textTertiary),
                          ),
                        ],
                      ),
                      style: context.text.body.copyWith(height: 1.4),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (message.quote != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        message.quote!,
                        style: context.text.bodyMuted.copyWith(height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (unread)
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.sm,
                    top: AppSpacing.sm,
                  ),
                  child: Container(
                    key: const ValueKey<String>('unread-dot'),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The text after the username, and the quote below it.
class _Message {
  const _Message(this.action, [this.quote]);

  final String action;
  final String? quote;

  static _Message of(AppNotification notification, AppState state) {
    final Post? post = notification.postId == null
        ? null
        : state.postById(notification.postId!);
    final Comment? comment = notification.commentId == null
        ? null
        : state.commentById(notification.commentId!);
    final Community? community = notification.communityId == null
        ? null
        : state.communityById(notification.communityId!);
    final String title = '“${post?.title ?? ''}”';
    final String club = community?.displayName ?? 'your club';

    switch (notification.type) {
      case NotificationType.comment:
        return _Message(' commented on your post $title', comment?.content);
      case NotificationType.reply:
        return _Message(' replied to your comment on $title', comment?.content);
      case NotificationType.upvote:
        // The actor is one of the people who upvoted, the rest are others.
        final int others = (post?.votes ?? 1) - 1;
        final String also = switch (others) {
          <= 0 => '',
          1 => ' and 1 other',
          _ => ' and $others others',
        };
        return _Message('$also upvoted your post $title');
      case NotificationType.event:
        final ClubEvent? event = notification.eventId == null
            ? null
            : state.eventById(notification.eventId!);
        return _Message(
          ' added an event in $club',
          event == null
              ? null
              : '${event.title} · ${Formatters.weekdayTime(event.startsAt)}',
        );
      case NotificationType.pinned:
        return _Message(' pinned a post in $club', post?.title);
    }
  }
}

/// The actor's avatar with a small colored circle in the corner that shows
/// what happened: a comment bubble, an upvote arrow, a pin...
class _AvatarWithIcon extends StatelessWidget {
  const _AvatarWithIcon({
    required this.name,
    required this.type,
    required this.ringColor,
  });

  final String name;
  final NotificationType type;

  /// Color of the thin ring around the small circle, so it looks cut out
  /// of the avatar.
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final (IconData icon, Color color) = switch (type) {
      NotificationType.comment => (Icons.mode_comment_rounded, p.accent),
      NotificationType.reply => (Icons.reply_rounded, p.accent),
      NotificationType.upvote => (Icons.arrow_upward_rounded, p.upvote),
      NotificationType.event => (Icons.event_rounded, p.success),
      NotificationType.pinned => (Icons.push_pin_rounded, p.success),
    };

    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          UserAvatar(name: name, radius: 22),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: ringColor, width: 2),
              ),
              child: Icon(icon, size: 11, color: p.onAccent),
            ),
          ),
        ],
      ),
    );
  }
}
