import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// "Join" / "Joined" toggle for a community.
/// Filled while not joined, a quiet outline once joined. Private communities show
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
    final TextStyle textStyle = context.text.pill.copyWith(
      fontWeight: FontWeight.w600,
    );
    // Joined and Requested are quiet outlines; Join and Request are the
    // call to action, filled with the brand color.
    if (isJoined || isRequested) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: _size,
          padding: _padding,
          textStyle: textStyle,
          foregroundColor: isRequested
              ? context.palette.textSecondary
              : context.palette.textPrimary,
        ),
        onPressed: onPressed,
        child: Text(isJoined ? 'Joined' : 'Requested'),
      );
    }
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: _size,
        padding: _padding,
        shape: const StadiumBorder(),
        textStyle: textStyle,
      ),
      onPressed: onPressed,
      child: Text(isPrivate ? 'Request' : 'Join'),
    );
  }
}
