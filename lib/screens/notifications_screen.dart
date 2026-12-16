import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_notification.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/notification_tile.dart';
import '../widgets/responsive_center.dart';

/// The bell in the app bar -> Notifications. Comments on the user's posts,
/// replies, upvotes and club news, newest first and grouped into Today,
/// This week and Earlier. Tapping one marks it read and opens the post or
/// the club's events.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  /// The heading a notification is listed under.
  static String sectionOf(DateTime time, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (!time.isBefore(today)) return 'Today';
    if (now.difference(time).inDays < 7) return 'This week';
    return 'Earlier';
  }

  void _open(BuildContext context, AppNotification notification) {
    AppStateScope.read(context).markNotificationRead(notification.id);
    if (notification.type == NotificationType.event) {
      AppRoutes.openCommunity(
        context,
        notification.communityId!,
        showEvents: true,
      );
    } else {
      AppRoutes.openPost(context, notification.postId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<AppNotification> notifications = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.done_all_rounded),
            tooltip: 'Mark all as read',
            onPressed: state.unreadNotificationCount == 0
                ? null
                : state.markAllNotificationsRead,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Notification settings',
            onPressed: () => AppRoutes.openNotificationSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: notifications.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  message:
                      'No notifications yet. Comments, replies and club '
                      'news will show up here.',
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  children: _items(context, notifications),
                ),
        ),
      ),
    );
  }

  List<Widget> _items(
    BuildContext context,
    List<AppNotification> notifications,
  ) {
    final DateTime now = DateTime.now();
    final List<Widget> items = <Widget>[];
    String? section;
    for (final AppNotification notification in notifications) {
      final String current = sectionOf(notification.createdAt, now);
      if (current != section) {
        section = current;
        items.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Text(current, style: context.text.sectionTitle),
          ),
        );
      }
      items.add(
        NotificationTile(
          notification: notification,
          onTap: () => _open(context, notification),
        ),
      );
    }
    return items;
  }
}
