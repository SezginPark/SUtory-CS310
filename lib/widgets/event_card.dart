import 'package:flutter/material.dart';

import '../models/club_event.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// One club event: a date box on the left, then the title, time, place,
/// how many people are going and the "I'm going" button.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onGoingPressed,
  });

  final ClubEvent event;
  final VoidCallback onGoingPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _DateBox(date: event.startsAt),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    event.title,
                    style: context.text.cardTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Formatters.weekdayTime(event.startsAt)} · '
                    '${event.place}',
                    style: context.text.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.people_outline_rounded,
                        size: 16,
                        color: context.palette.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${event.going} going',
                          style: context.text.meta,
                        ),
                      ),
                      _GoingButton(
                        isGoing: event.isGoing,
                        onPressed: onGoingPressed,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Month and day in a soft accent square, e.g. "DEC / 16".
class _DateBox extends StatelessWidget {
  const _DateBox({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: <Widget>[
          Text(
            Formatters.monthShort(date),
            style: context.text.meta.copyWith(
              color: p.accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          Text(
            '${date.day}',
            style: context.text.heading.copyWith(color: p.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Outlined "I'm going" that turns into a filled "Going" with a check.
class _GoingButton extends StatelessWidget {
  const _GoingButton({required this.isGoing, required this.onPressed});

  final bool isGoing;
  final VoidCallback onPressed;

  static const Size _size = Size(0, 34);
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    if (isGoing) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: _size,
          padding: _padding,
          shape: const StadiumBorder(),
          textStyle: context.text.pill,
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.check_rounded, size: 16),
        label: const Text('Going'),
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: _size,
        padding: _padding,
        textStyle: context.text.pill,
      ),
      onPressed: onPressed,
      child: const Text("I'm going"),
    );
  }
}
