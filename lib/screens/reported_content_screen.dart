import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';

/// Community page -> Reports, for the admins of the community. Lists the
/// reported posts and comments, most reported first. For each one the
/// admin either removes it or keeps it (its reports are cleared). Content
/// reported by [Post.hideAfterReports] users is already hidden from
/// everyone else until the admin decides.
class ReportedContentScreen extends StatelessWidget {
  const ReportedContentScreen({super.key, required this.communityId});

  final String communityId;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final Community? community = state.communityById(communityId);
    final ({List<Post> posts, List<Comment> comments}) reported = state
        .reportedContentIn(communityId);
    final bool isAdmin = state.isAdminOf(communityId);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          community == null ? 'Reports' : 'Reports in ${community.displayName}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: !isAdmin
              ? const EmptyState(
                  icon: Icons.lock_outline_rounded,
                  message: 'Only the admins of this community see reports.',
                )
              : reported.posts.isEmpty && reported.comments.isEmpty
              ? const EmptyState(
                  icon: Icons.verified_user_outlined,
                  message: 'Nothing is reported. All clear!',
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: <Widget>[
                    for (final Post post in reported.posts)
                      _ReportCard(
                        key: ValueKey<String>('reported-${post.id}'),
                        kind: 'Post',
                        author: state.userById(post.authorId),
                        text: post.title,
                        reportCount: post.reportCount,
                        createdAt: post.createdAt,
                        onOpen: () => AppRoutes.openPost(context, post.id),
                        onKeep: () => _keep(
                          context,
                          () => state.keepReportedPost(post.id),
                        ),
                        onRemove: () => _remove(
                          context,
                          'post',
                          () => state.deletePost(post.id),
                        ),
                      ),
                    for (final Comment comment in reported.comments)
                      _ReportCard(
                        key: ValueKey<String>('reported-${comment.id}'),
                        kind: 'Comment',
                        author: state.userById(comment.authorId),
                        text: comment.content,
                        reportCount: comment.reportCount,
                        createdAt: comment.createdAt,
                        onOpen: () =>
                            AppRoutes.openPost(context, comment.postId),
                        onKeep: () => _keep(
                          context,
                          () => state.keepReportedComment(comment.id),
                        ),
                        onRemove: () => _remove(
                          context,
                          'comment',
                          () => state.deleteComment(comment.id),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  void _keep(BuildContext context, VoidCallback keep) {
    keep();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Kept. It is shown to everyone again.')),
      );
  }

  Future<void> _remove(
    BuildContext context,
    String what,
    VoidCallback remove,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            scrollable: true,
            title: Text('Remove this $what?'),
            content: const Text("It is deleted for everyone. This can't be "
                'undone.'),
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
    remove();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('The $what was removed.')));
  }
}

/// One reported post or comment with Keep and Remove.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    super.key,
    required this.kind,
    required this.author,
    required this.text,
    required this.reportCount,
    required this.createdAt,
    required this.onOpen,
    required this.onKeep,
    required this.onRemove,
  });

  final String kind;
  final AppUser author;
  final String text;
  final int reportCount;
  final DateTime createdAt;
  final VoidCallback onOpen;
  final VoidCallback onKeep;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool hidden = reportCount >= Post.hideAfterReports;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: onOpen,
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
                      '$kind · reported by $reportCount'
                      '${reportCount == 1 ? ' user' : ' users'}'
                      '${hidden ? ' · hidden' : ''}',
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
                style: context.text.body,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${author.handle} · ${Formatters.timeAgo(createdAt)}',
                style: context.text.meta,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(onPressed: onKeep, child: const Text('Keep')),
                  const SizedBox(width: AppSpacing.xs),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.error,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onRemove,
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
}
