import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_spacing.dart';

/// Small grey chip that opens a dropdown list, e.g. the sort order
/// "⇅ New ⌄" on the feeds. The selected option has a check mark.
class PillDropdown<T> extends StatelessWidget {
  const PillDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.icon = Icons.swap_vert_rounded,
  });

  /// What the chip chooses, e.g. "Sort". Used for the tooltip.
  final String label;
  final T value;

  /// Every selectable value with the text shown for it.
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  /// Small icon in front of the selected option.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      tooltip: '$label options',
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (BuildContext context) {
        return <PopupMenuEntry<T>>[
          for (final MapEntry<T, String> option in options.entries)
            PopupMenuItem<T>(
              value: option.key,
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.check,
                    size: 18,
                    color: option.key == value
                        ? context.palette.textPrimary
                        : Colors.transparent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(option.value, style: context.text.body),
                ],
              ),
            ),
        ];
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: context.palette.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                options[value] ?? '',
                style: context.text.pill,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
