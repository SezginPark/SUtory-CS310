import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/community_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/load_error.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/post_card.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 8 - Search. Shown in place of the current tab while the
/// search box in the app bar is active. Results update while the user
/// types; the pills filter them to All, Posts or Communities.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.query});

  /// Text typed into the app bar search box.
  final String query;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  SearchFilter _filter = SearchFilter.all;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final String query = widget.query.trim();

    final List<Post> posts = _filter == SearchFilter.communities
        ? const <Post>[]
        : state.searchPosts(query);
    final List<Community> communities = _filter == SearchFilter.posts
        ? const <Community>[]
        : state.searchCommunities(query);
    // Communities come from the database: while they load (or if loading
    // failed) the Communities part shows a spinner or the error instead.
    final bool showCommunities = _filter != SearchFilter.posts;
    final LoadStatus communitiesStatus = state.communitiesStatus;
    final bool communitiesPending =
        showCommunities && communitiesStatus != LoadStatus.ready;
    final bool nothingFound =
        posts.isEmpty && communities.isEmpty && !communitiesPending;

    return ResponsiveCenter(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.xl,
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PillTabs(
              labels: <String>[
                for (final SearchFilter filter in SearchFilter.values)
                  filter.label,
              ],
              selectedIndex: _filter.index,
              onSelected: (int index) {
                setState(() => _filter = SearchFilter.values[index]);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (communitiesPending && communitiesStatus == LoadStatus.loading)
            const LoadingIndicator(),
          if (communitiesPending && communitiesStatus == LoadStatus.error)
            LoadError(
              message: state.communitiesError ?? 'Could not load communities.',
              onRetry: state.reloadCommunities,
            ),
          if (nothingFound)
            EmptyState(
              icon: Icons.search_off_rounded,
              message: query.isEmpty
                  ? 'Nothing to show yet.'
                  : 'No results for "$query".',
            ),
          if (communities.isNotEmpty)
            _SectionHeader(title: 'Communities', count: communities.length),
          for (final Community community in communities)
            CommunityTile(
              key: ValueKey<String>(community.id),
              community: community,
              onTap: () => AppRoutes.openCommunity(context, community.id),
            ),
          if (posts.isNotEmpty)
            _SectionHeader(
              title: query.isEmpty ? 'Latest posts' : 'Posts',
              count: posts.length,
            ),
          for (final Post post in posts)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: PostCard(
                key: ValueKey<String>(post.id),
                post: post,
                onTap: () => AppRoutes.openPost(context, post.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// Section title with the number of results next to it.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Text(title, style: context.text.sectionTitle),
          const SizedBox(width: 6),
          Text('$count', style: context.text.meta),
        ],
      ),
    );
  }
}
