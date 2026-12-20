import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Asks the moderator to confirm banning [handle]. Gives true if they did.
Future<bool> confirmBan(BuildContext context, String handle) async {
  return await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          scrollable: true,
          title: Text('Ban $handle?'),
          content: const Text(
            'They can no longer log in, and all of their posts and comments '
            'are hidden from everyone. You can lift the ban on the Admin '
            'panel.',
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
              child: const Text('Ban'),
            ),
          ],
        ),
      ) ??
      false;
}
