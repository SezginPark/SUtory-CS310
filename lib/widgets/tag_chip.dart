import 'package:flutter/material.dart';

import '../models/post_tag.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Icon and color of every [PostTag], taken from the theme palette.
extension PostTagStyle on PostTag {
  IconData get icon {
    return switch (this) {
      PostTag.question => Icons.help_outline_rounded,
      PostTag.discussion => Icons.forum_outlined,
      PostTag.forSale => Icons.sell_outlined,
      PostTag.lostFound => Icons.travel_explore_rounded,
      PostTag.event => Icons.event_outlined,
    };
  }

  Color color(AppPalette p) {
    return switch (this) {
      PostTag.question => p.accent,
      PostTag.discussion => p.textSecondary,
      PostTag.forSale => p.success,
      PostTag.lostFound => p.upvote,
      PostTag.event => p.downvote,
    };
  }
}

/// Small tinted label with the post's tag, e.g. "? Question".
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.tag});

  final PostTag tag;

  @override
  Widget build(BuildContext context) {
    return _TintedLabel(
      icon: tag.icon,
      label: tag.label,
      color: tag.color(context.palette),
    );
  }
}

/// Green "Solved" / "Sold" / "Found" badge next to the tag.
class SolvedBadge extends StatelessWidget {
  const SolvedBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return _TintedLabel(
      icon: Icons.check_circle_rounded,
      label: label,
      color: context.palette.success,
    );
  }
}

class _TintedLabel extends StatelessWidget {
  const _TintedLabel({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: context.text.meta.copyWith(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
