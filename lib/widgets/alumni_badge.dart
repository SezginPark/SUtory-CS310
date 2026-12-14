import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Small "Alumni" label shown next to the name of graduates. It is added
/// automatically for accounts with an alumni email address.
class AlumniBadge extends StatelessWidget {
  const AlumniBadge({super.key, this.large = false});

  /// The bigger version used under the name on the profile.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: 'Sabancı University alumni',
      child: Container(
        padding: large
            ? const EdgeInsets.fromLTRB(8, 4, 10, 4)
            : const EdgeInsets.fromLTRB(5, 1, 7, 1),
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: p.border, width: 0.6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.school_rounded, size: large ? 15 : 12, color: p.accent),
            SizedBox(width: large ? 5 : 3),
            Text(
              'Alumni',
              style: context.text.meta.copyWith(
                color: p.textPrimary,
                fontSize: large ? 12.5 : 10.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Meta line such as "su/Courses · 2h · @coffee_addict" that ends with an
/// [AlumniBadge] when [showBadge] is true. A long line is cut before the
/// badge, so the badge always stays visible.
class MetaLineWithBadge extends StatelessWidget {
  const MetaLineWithBadge({
    super.key,
    required this.text,
    required this.showBadge,
    this.maxLines = 1,
  });

  final String text;
  final bool showBadge;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final Widget line = Text(
      text,
      style: context.text.meta,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
    if (!showBadge) return line;
    return Row(
      children: <Widget>[
        Flexible(child: line),
        const SizedBox(width: 6),
        const AlumniBadge(),
      ],
    );
  }
}
