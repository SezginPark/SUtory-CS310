import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Verified check shown next to the name of an official club.
class OfficialBadge extends StatelessWidget {
  const OfficialBadge({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Official club',
      child: Icon(
        Icons.verified_rounded,
        size: size,
        color: context.palette.accent,
        semanticLabel: 'Official club',
      ),
    );
  }
}
