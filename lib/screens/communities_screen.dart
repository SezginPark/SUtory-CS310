import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/community.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/community_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/load_error.dart';
import '../widgets/responsive_center.dart';

/// Joins or leaves the community. If saving it fails, the change is undone
/// and a SnackBar tells the user why.
Future<void> toggleJoinWithFeedback(
  BuildContext context,
  String communityId,
) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String? error = await AppStateScope.read(
    context,
  ).toggleJoin(communityId);
  if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(error)));
  }
}

/// Wireframe 4 - Communities. Topic boards with member counts and a
/// Join / Joined toggle. Shown inside the main shell. The list comes from
/// the database, so it shows a spinner while loading and a "Try again"
/// button if loading failed.
class CommunitiesScreen extends StatelessWidget {
  const CommunitiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<Community> communities = state.communities;

    switch (state.communitiesStatus) {
      case LoadStatus.loading:
        return const LoadingIndicator();
      case LoadStatus.error:
        return Center(
          child: LoadError(
            message: state.communitiesError ?? 'Could not load communities.',
            onRetry: state.reloadCommunities,
          ),
        );
      case LoadStatus.ready:
        break;
    }

    if (communities.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.groups_outlined,
          message: 'There are no communities yet.',
        ),
      );
    }

    return ResponsiveCenter(
      child: ListView.separated(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        // The first row starts a new community.
        itemCount: communities.length + 1,
        separatorBuilder: (BuildContext context, int index) {
          return const Divider(indent: 72, height: 1);
        },
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) return const _NewCommunityRow();
          final Community community = communities[index - 1];
          return CommunityTile(
            key: ValueKey<String>(community.id),
            community: community,
            onTap: () => AppRoutes.openCommunity(context, community.id),
            onJoinPressed: () => toggleJoinWithFeedback(context, community.id),
          );
        },
      ),
    );
  }
}

/// "New community" row at the top of the list: opens the form to start a
/// public or private community.
class _NewCommunityRow extends StatelessWidget {
  const _NewCommunityRow();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return InkWell(
      onTap: () => AppRoutes.openCommunityForm(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_rounded, color: p.accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'New community',
                    style: context.text.cardTitle.copyWith(color: p.accent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Start your own public or private community',
                    style: context.text.meta,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textTertiary),
          ],
        ),
      ),
    );
  }
}
