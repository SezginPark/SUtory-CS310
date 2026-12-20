import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/comment.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../models/report_record.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs/ban_user_dialog.dart';
import '../widgets/dialogs/report_post_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';

/// Settings -> Moderation, only for the app moderators. Every reported
/// post and comment of every community, private ones too, also when a
/// community admin chose to keep it. The moderator removes it, or
/// dismisses the reports when nothing is wrong.
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<ReportedItem> items = state.moderationQueue;

    return Scaffold(
      appBar: AppBar(title: const Text('Moderation')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: !state.isModerator
              ? const EmptyState(
                  icon: Icons.lock_outline_rounded,
                  message: 'Only the app moderators see this page.',
                )
              : items.isEmpty
              ? const EmptyState(
                  icon: Icons.verified_user_outlined,
                  message: 'No open reports. All clear!',
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: <Widget>[
                    for (final ReportedItem item in items)
                      ReportedItemCard(
                        key: ValueKey<String>('moderation-${item.targetId}'),
                        item: item,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// One reported post or comment with Dismiss, Ban (the author) and
/// Remove. Used on the Moderation page and on the Admin panel.
class ReportedItemCard extends StatelessWidget {
  const ReportedItemCard({super.key, required this.item});

  final ReportedItem item;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppPalette p = context.palette;
    final Post? post = state.postById(item.postId);
    final String? commentId = item.commentId;
    final Comment? comment = commentId == null
        ? null
        : state.commentById(commentId);
    final bool removed = commentId == null ? post == null : comment == null;
    final Community? community = post == null
        ? null
        : state.communityById(post.communityId);
    final String text = removed
        ? 'Already removed'
        : (comment?.content ?? post!.title);
    final Map<String, ReportReason> reasons = ReportReason.values.asNameMap();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: post == null
            ? null
            : () => AppRoutes.openPost(context, item.postId),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.flag_rounded, size: 16, color: p.error),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      '${item.isAboutComment ? 'Comment' : 'Post'}'
                      ' · ${item.count}'
                      '${item.count == 1 ? ' report' : ' reports'}'
                      '${community == null ? '' : ' · ${community.displayName}'}',
                      overflow: TextOverflow.ellipsis,
                      style: context.text.meta.copyWith(
                        color: p.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: removed ? context.text.bodyMuted : context.text.body,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${state.userById(item.authorId).handle} · '
                '${item.reasons.map((String r) => reasons[r]?.label ?? r).join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.meta,
              ),
              const SizedBox(height: AppSpacing.sm),
              // Wraps on narrow phones instead of overflowing.
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: <Widget>[
                  TextButton(
                    onPressed: () => _dismiss(context, state),
                    child: const Text('Dismiss'),
                  ),
                  if (state.isBanned(item.authorId))
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text(
                        'Banned',
                        style: context.text.meta.copyWith(
                          color: p.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else if (state.canBan(item.authorId))
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: p.error),
                      onPressed: () => _ban(context, state),
                      icon: const Icon(Icons.block_rounded, size: 18),
                      label: const Text('Ban'),
                    ),
                  if (!removed)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.error,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _remove(context, state),
                      child: const Text('Remove'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dismiss(BuildContext context, AppState state) {
    state.dismissReports(item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Reports dismissed. It is shown again.')),
      );
  }

  Future<void> _ban(BuildContext context, AppState state) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String handle = state.userById(item.authorId).handle;
    final bool confirmed = await confirmBan(context, handle);
    if (!confirmed) return;
    state.banAuthor(item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$handle was banned.')));
  }

  Future<void> _remove(BuildContext context, AppState state) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String what = item.isAboutComment ? 'comment' : 'post';
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            scrollable: true,
            title: Text('Remove this $what?'),
            content: const Text(
              "It is deleted for everyone, also if a community admin kept "
              "it. This can't be undone.",
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: dialogContext.palette.error,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    state.moderatorRemove(item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('The $what was removed.')));
  }
}
