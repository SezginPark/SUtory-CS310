import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../state/app_state.dart';
import '../../state/app_state_scope.dart';
import '../../theme/app_theme.dart';

/// Blocks [user] after the user confirms, or unblocks them right away.
/// Shows a snack bar with the result. Used on profiles, in chats and in
/// Settings -> Blocked users.
Future<void> toggleBlockUser(BuildContext context, AppUser user) async {
  final AppState state = AppStateScope.read(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final bool block = !state.isBlocked(user.id);
  if (block) {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        scrollable: true,
        title: Text('Block ${user.handle}?'),
        content: Text(
          'You will not see their posts, comments or messages, and they '
          'will not be able to message you. They are not told that you '
          'blocked them. You can unblock them any time in Settings.',
          style: dialogContext.text.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dialogContext.palette.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }
  state.setBlocked(user.id, blocked: block);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          block ? '${user.handle} is blocked' : '${user.handle} is unblocked',
        ),
      ),
    );
}
