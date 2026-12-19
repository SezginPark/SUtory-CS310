import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Up arrow, score and down arrow in one row.
///
/// On posts it is a rounded pill ([pill] true) that takes the color of the
/// user's vote, like on the big social apps: orange after an upvote, blue
/// after a downvote. On comments it is the same row without the pill.
class VoteControl extends StatelessWidget {
  const VoteControl({
    super.key,
    required this.score,
    required this.userVote,
    required this.onUpvote,
    required this.onDownvote,
    this.pill = false,
  });

  final int score;

  /// 1 = upvoted, -1 = downvoted, 0 = no vote.
  final int userVote;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color? voteColor = switch (userVote) {
      1 => p.upvote,
      -1 => p.downvote,
      _ => null,
    };
    // In a colored pill everything is white; otherwise the active arrow
    // and the score take the vote's color.
    final bool colored = pill && voteColor != null;
    final Color idle = colored ? Colors.white : p.textSecondary;
    final Color scoreColor = colored ? Colors.white : (voteColor ?? idle);

    final Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _VoteArrow(
          icon: userVote == 1
              ? Icons.arrow_upward_rounded
              : Icons.arrow_upward_outlined,
          tooltip: 'Upvote',
          color: userVote == 1 && !colored ? p.upvote : idle,
          onPressed: onUpvote,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 18),
          child: Text(
            Formatters.compactCount(score),
            textAlign: TextAlign.center,
            style: context.text.label.copyWith(
              color: scoreColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        _VoteArrow(
          icon: Icons.arrow_downward_rounded,
          tooltip: 'Downvote',
          color: userVote == -1 && !colored ? p.downvote : idle,
          onPressed: onDownvote,
        ),
      ],
    );
    if (!pill) return row;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: voteColor ?? p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: row,
    );
  }
}

class _VoteArrow extends StatelessWidget {
  const _VoteArrow({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      iconSize: 19,
      tooltip: tooltip,
      color: color,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onPressed,
    );
  }
}
