import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../app_buttons.dart';

/// Shows a confirmation dialog after a form was submitted successfully
/// (sign up, new post, edited post). Completes when the user taps the button.
Future<void> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  String buttonLabel = 'OK',
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        scrollable: true,
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.palette.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: context.palette.accent,
            size: 30,
          ),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: <Widget>[
          PillFilledButton(
            label: buttonLabel,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      );
    },
  );
}
