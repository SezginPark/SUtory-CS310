import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small lock shown next to the name of a private community.
class PrivateBadge extends StatelessWidget {
  const PrivateBadge({super.key, this.size = 15});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Private community',
      child: Icon(
        Icons.lock_rounded,
        size: size,
        color: context.palette.textSecondary,
        semanticLabel: 'Private community',
      ),
    );
  }
}
