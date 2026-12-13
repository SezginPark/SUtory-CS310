import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Icon and message shown when a list has nothing to display. The icon
/// sits in a soft grey circle.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: p.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            style: context.text.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
