import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'app_bottom_nav.dart';

/// What the Create button of the bottom bar can make.
enum _CreateChoice { post, community }

/// Opens the sheet behind the Create button: a new post or a new
/// community. On a community page pass [communityId], so a new post starts
/// in that community when the user is a member.
Future<void> showCreateSheet(
  BuildContext context, {
  String? communityId,
}) async {
  final _CreateChoice? choice = await showModalBottomSheet<_CreateChoice>(
    context: context,
    builder: (BuildContext context) => const _CreateSheet(),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _CreateChoice.post:
      _newPost(context, communityId);
    case _CreateChoice.community:
      await AppRoutes.openCommunityForm(context);
  }
}

/// Opens Create Post. Posting needs a membership, so a user who joined no
/// community yet is pointed to the Communities tab instead.
void _newPost(BuildContext context, String? communityId) {
  final AppState state = AppStateScope.read(context);
  if (state.postableCommunities.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Join a community first to write a post.'),
          action: SnackBarAction(
            label: 'Browse',
            onPressed: () {
              state.selectTab(AppBottomNav.communitiesTab);
              AppRoutes.backToMain(context);
            },
          ),
        ),
      );
    return;
  }
  final bool canPostHere = communityId != null && state.canPostIn(communityId);
  AppRoutes.openPostForm(
    context,
    communityId: canPostHere ? communityId : null,
  );
}

class _CreateSheet extends StatelessWidget {
  const _CreateSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Create', style: context.text.heading),
            const SizedBox(height: AppSpacing.md),
            _Option(
              icon: Icons.edit_note_rounded,
              title: 'Post',
              subtitle: 'Ask, share or sell something in a community',
              onTap: () => Navigator.of(context).pop(_CreateChoice.post),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Option(
              icon: Icons.group_add_outlined,
              title: 'Community',
              subtitle: 'Start your own public or private community',
              onTap: () => Navigator.of(context).pop(_CreateChoice.community),
            ),
          ],
        ),
      ),
    );
  }
}

/// One big, tappable row of the create sheet.
class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BorderRadius radius = BorderRadius.circular(AppRadius.lg);
    return Material(
      color: p.surfaceMuted,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: p.accent),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: context.text.cardTitle),
                    Text(subtitle, style: context.text.meta),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
