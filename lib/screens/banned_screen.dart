import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_center.dart';

/// Shown instead of the app to a user an app moderator banned. Only Log
/// out is offered.
class BannedScreen extends StatelessWidget {
  const BannedScreen({super.key, required this.onLogOut});

  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: p.error.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.block_rounded, size: 36, color: p.error),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Your account is banned',
                    style: context.text.heading,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'An admin banned this account for breaking the SUtory '
                    'rules. You can no longer post, comment or message.',
                    style: context.text.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  OutlinedButton(
                    onPressed: onLogOut,
                    child: const Text('Log out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
