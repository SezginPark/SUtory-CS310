import 'package:flutter/material.dart';

import '../models/poll.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// The options of a [Poll]. Before the user votes they are plain outlined
/// rows; after voting every row fills up to its share of the votes and the
/// user's choice is highlighted. Tapping the chosen option again takes the
/// vote back.
class PollView extends StatelessWidget {
  const PollView({super.key, required this.poll, this.onVote});

  final Poll poll;

  /// Called with the tapped option. When null the poll is read only
  /// (preview in the edit form).
  final ValueChanged<int>? onVote;

  @override
  Widget build(BuildContext context) {
    final int total = poll.totalVotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < poll.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _PollOption(
              text: poll.options[i],
              share: poll.shareOf(i),
              isChosen: poll.userChoice == i,
              showResults: poll.hasVoted,
              onTap: onVote == null ? null : () => onVote!(i),
            ),
          ),
        Text(
          '${Formatters.compactCount(total)} ${total == 1 ? 'vote' : 'votes'}'
          '${poll.hasVoted ? ' · You voted' : ''}',
          style: context.text.meta,
        ),
      ],
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({
    required this.text,
    required this.share,
    required this.isChosen,
    required this.showResults,
    required this.onTap,
  });

  final String text;
  final double share;
  final bool isChosen;
  final bool showResults;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BorderRadius radius = BorderRadius.circular(10);

    return Semantics(
      button: onTap != null,
      selected: isChosen,
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: isChosen ? p.accent : p.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              // The result bar grows from the left once the user voted.
              if (showResults)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: share),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext context, double value, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: ColoredBox(
                          color: isChosen ? p.accentSoft : p.surfaceMuted,
                        ),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.body.copyWith(
                          fontWeight: isChosen
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (isChosen) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: p.accent,
                      ),
                    ],
                    if (showResults) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${(share * 100).round()}%',
                        style: context.text.label.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isChosen ? p.accent : p.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
