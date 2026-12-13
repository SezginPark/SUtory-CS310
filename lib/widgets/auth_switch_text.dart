import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// "Don't have an account? Sign up" under the login and sign-up forms:
/// the question in grey and the action in the accent color.
class AuthSwitchText extends StatelessWidget {
  const AuthSwitchText({
    super.key,
    required this.question,
    required this.action,
  });

  final String question;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: '$question ',
        style: context.text.body.copyWith(color: context.palette.textSecondary),
        children: <InlineSpan>[
          TextSpan(
            text: action,
            style: context.text.body.copyWith(
              color: context.palette.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
