import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// "Join" / "Joined" toggle for a community.
/// Outlined while not joined, filled once joined. Private communities show
/// "Request" instead, and "Requested" while an admin has not answered.
class JoinButton extends StatelessWidget {
  const JoinButton({
    super.key,
    required this.isJoined,
    required this.onPressed,
    this.isPrivate = false,
    this.isRequested = false,
  });

  final bool isJoined;
  final VoidCallback onPressed;
  final bool isPrivate;
  final bool isRequested;

  static const Size _size = Size(84, 36);
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
  );

  @override
  Widget build(BuildContext context) {
    if (isJoined) {
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: _size,
          padding: _padding,
          shape: const StadiumBorder(),
          textStyle: context.text.pill,
        ),
        onPressed: onPressed,
        child: const Text('Joined'),
      );
    }
    final String label = isRequested
        ? 'Requested'
        : isPrivate
        ? 'Request'
        : 'Join';
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: _size,
        padding: _padding,
        textStyle: context.text.pill,
        foregroundColor: isRequested ? context.palette.textSecondary : null,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
