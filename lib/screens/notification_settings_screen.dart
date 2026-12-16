import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_center.dart';

/// Settings -> Notifications, or the gear on the Notifications page. One
/// switch per type of notification. A type that is turned off disappears
/// from the Notifications page and from the count on the bell.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  /// Title, explanation and icon of the switch for each type.
  static (String, String, IconData) describe(NotificationType type) {
    return switch (type) {
      NotificationType.comment => (
        'Comments',
        'When someone comments on your post.',
        Icons.mode_comment_outlined,
      ),
      NotificationType.reply => (
        'Replies',
        'When someone replies to your comment.',
        Icons.reply_rounded,
      ),
      NotificationType.upvote => (
        'Upvotes',
        'When people upvote your post.',
        Icons.arrow_upward_rounded,
      ),
      NotificationType.event => (
        'Club events',
        'When a club you joined adds an event.',
        Icons.event_outlined,
      ),
      NotificationType.pinned => (
        'Pinned posts',
        'When an admin pins a post in a club you joined.',
        Icons.push_pin_outlined,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: AppSpacing.screen,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xs,
                  bottom: AppSpacing.sm,
                ),
                child: Text(
                  'Choose which notifications you want to get.',
                  style: context.text.meta,
                ),
              ),
              Card(
                child: Column(
                  children: <Widget>[
                    for (final NotificationType type in NotificationType.values)
                      _TypeSwitch(
                        type: type,
                        value: state.isNotificationTypeEnabled(type),
                        onChanged: (bool enabled) =>
                            state.setNotificationTypeEnabled(type, enabled),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row with the title, explanation and switch of a notification type.
class _TypeSwitch extends StatelessWidget {
  const _TypeSwitch({
    required this.type,
    required this.value,
    required this.onChanged,
  });

  final NotificationType type;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final (String title, String subtitle, IconData icon) =
        NotificationSettingsScreen.describe(type);
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle, style: context.text.meta),
    );
  }
}
