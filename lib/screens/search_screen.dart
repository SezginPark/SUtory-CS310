import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../state/search_history.dart';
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
/// types; the pills filter them to All, Posts or Communities. While the
/// box is empty, the user's recent searches are listed at the top.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.query, this.onSearchAgain});

  /// Text typed into the app bar search box.
  final String query;

  /// Puts a tapped recent search back into the search box.
  final ValueChanged<String>? onSearchAgain;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  SearchFilter _filter = SearchFilter.all;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final SearchHistory history = context.watch<SearchHistory>();
    final String query = widget.query.trim();
    final List<String> recent = query.isEmpty
        ? history.items
        : const <String>[];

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
          if (recent.isNotEmpty)
            _RecentSearches(
              searches: recent,
              onTap: (String search) => widget.onSearchAgain?.call(search),
              onRemove: history.remove,
              onClear: history.clear,
            ),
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
              onTap: () {
                history.add(query);
                AppRoutes.openCommunity(context, community.id);
              },
            ),
          if (posts.isNotEmpty)
            _SectionHeader(
              title: query.isEmpty ? 'Latest posts' : 'Posts',
              count: posts.length,
            ),
          for (final Post post in posts)
            PostCard(
              key: ValueKey<String>(post.id),
              post: post,
              onTap: () {
                history.add(query);
                AppRoutes.openPost(context, post.id);
              },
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

/// The user's recent searches, newest first. Tapping one searches for it
/// again; the x removes it and Clear removes them all.
class _RecentSearches extends StatelessWidget {
  const _RecentSearches({
    required this.searches,
    required this.onTap,
    required this.onRemove,
    required this.onClear,
  });

  final List<String> searches;
  final ValueChanged<String> onTap;
  final ValueChanged<String> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.lg, right: 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Recent searches',
                  style: context.text.sectionTitle,
                ),
              ),
              TextButton(onPressed: onClear, child: const Text('Clear')),
            ],
          ),
        ),
        for (final String search in searches)
          ListTile(
            key: ValueKey<String>('recent_$search'),
            dense: true,
            contentPadding: const EdgeInsets.only(left: AppSpacing.lg),
            leading: Icon(Icons.history_rounded, color: p.textSecondary),
            title: Text(
              search,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.body,
            ),
            trailing: IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: p.textTertiary),
              tooltip: 'Remove from recent searches',
              onPressed: () => onRemove(search),
            ),
            onTap: () => onTap(search),
          ),
      ],
    );
  }
}
