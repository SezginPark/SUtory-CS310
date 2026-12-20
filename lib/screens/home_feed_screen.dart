import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../models/post_tag.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../state/settings_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/community_avatar.dart';
import '../widgets/empty_state.dart';
import '../widgets/feed_filter_bar.dart';
import '../widgets/load_error.dart';
import '../widgets/post_card.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 3 - Home Feed. A greeting, a row of the user's communities
/// for quick access, then the posts as cards: by default only from the
/// communities the user joined plus the user's own posts. The bar above
/// the posts switches to all communities, sorts the posts (New / Vote
/// Count) and filters them by tag. Shown inside the main shell.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  FeedScope _scope = FeedScope.joined;
  PostSort _sort = PostSort.newest;
  PostTag? _tag;

  void _browseCommunities() {
    AppStateScope.read(context).selectTab(AppBottomNav.communitiesTab);
  }

  Widget _emptyState(AppState state) {
    // The posts are still on their way from Firestore.
    if (state.postsLoading || state.communitiesStatus == LoadStatus.loading) {
      return const LoadingIndicator();
    }
    if (state.communitiesStatus == LoadStatus.error) {
      return LoadError(
        message: state.communitiesError ?? 'Could not load the feed.',
        onRetry: state.reloadCommunities,
      );
    }
    if (_tag != null) {
      return EmptyState(
        icon: Icons.filter_alt_off_outlined,
        message: 'No posts tagged "${_tag!.label}" yet.',
        actionLabel: 'Show all posts',
        onAction: () => setState(() => _tag = null),
      );
    }
    if (_scope == FeedScope.joined) {
      return EmptyState(
        icon: Icons.forum_outlined,
        message: state.hasJoinedCommunities
            ? 'Your communities are quiet for now. See what the rest of '
                  'campus is talking about.'
            : 'Nothing here yet. Join communities to see their posts here.',
        actionLabel: state.hasJoinedCommunities
            ? 'Show all communities'
            : 'Browse communities',
        onAction: state.hasJoinedCommunities
            ? () => setState(() => _scope = FeedScope.all)
            : _browseCommunities,
      );
    }
    return const EmptyState(
      icon: Icons.forum_outlined,
      message: 'No posts yet. Tap Create to write the first one.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<Post> posts = state.homeFeed(
      scope: _scope,
      sort: _sort,
      tag: _tag,
    );
    final List<Community> joined = <Community>[
      for (final Community community in state.communities)
        if (community.isJoined) community,
    ];
    final List<Post> trending = state.trendingPosts();

    // Everything above the posts. The posts are built lazily below them.
    final List<Widget> top = <Widget>[
      _padded(
        _GreetingCard(
          username: state.currentUser.username,
          newToday: _newToday(state),
          christmas: SettingsScope.of(context).snowEnabled,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      _CommunityStrip(
        communities: joined,
        onOpen: (Community community) =>
            AppRoutes.openCommunity(context, community.id),
        onExplore: _browseCommunities,
      ),
      _sectionDivider(context),
      if (trending.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        _TrendingSection(
          posts: trending,
          onOpen: (Post post) => AppRoutes.openPost(context, post.id),
          onSeeAll: () => setState(() {
            _scope = FeedScope.all;
            _sort = PostSort.hot;
            _tag = null;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        _sectionDivider(context),
      ],
      const SizedBox(height: AppSpacing.md),
      FeedFilterBar(
        scope: _scope,
        onScopeChanged: (FeedScope scope) => setState(() => _scope = scope),
        sort: _sort,
        onSortChanged: (PostSort sort) => setState(() => _sort = sort),
        tag: _tag,
        onTagChanged: (PostTag? tag) => setState(() => _tag = tag),
      ),
      const SizedBox(height: AppSpacing.sm),
      _sectionDivider(context),
    ];

    return ResponsiveCenter(
      child: ListView.builder(
        // No side padding: the strips, the filter bar and the posts run
        // edge to edge, like a social feed.
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.xl,
        ),
        itemCount: top.length + (posts.isEmpty ? 1 : posts.length),
        itemBuilder: (BuildContext context, int index) {
          if (index < top.length) return top[index];
          if (posts.isEmpty) return _emptyState(state);
          final Post post = posts[index - top.length];
          return PostCard(
            key: ValueKey<String>(post.id),
            post: post,
            onTap: () => AppRoutes.openPost(context, post.id),
          );
        },
      ),
    );
  }

  Widget _sectionDivider(BuildContext context) {
    return Divider(height: 1, thickness: 1, color: context.palette.border);
  }

  /// Posts from the last 24 hours in the user's communities, written by
  /// someone else.
  int _newToday(AppState state) {
    final DateTime since = DateTime.now().subtract(const Duration(days: 1));
    return state
        .homeFeed()
        .where(
          (Post post) =>
              !state.isOwnPost(post) && post.createdAt.isAfter(since),
        )
        .length;
  }

  Widget _padded(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: child,
    );
  }
}

/// Compact greeting at the top of the feed: the time of day, the user's
/// name and how many new posts are waiting in their communities.
class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.username,
    required this.newToday,
    this.christmas = false,
  });

  final String username;
  final int newToday;

  /// In Christmas mode the greeting wishes a merry Christmas.
  final bool christmas;

  static String _greeting(DateTime now) {
    if (now.hour >= 5 && now.hour < 12) return 'Good morning';
    if (now.hour >= 12 && now.hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String subtitle = switch (newToday) {
      0 => "You're all caught up. See what's new around campus.",
      1 => '1 new post in your communities today.',
      _ => '$newToday new posts in your communities today.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          christmas
              ? 'Merry Christmas, $username 🎄'
              : '${_greeting(DateTime.now())}, $username',
          style: context.text.heading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Row(
          children: <Widget>[
            if (newToday > 0) ...<Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: p.upvote,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(child: Text(subtitle, style: context.text.meta)),
          ],
        ),
      ],
    );
  }
}

/// "Hot this week": the posts with the most votes and comments in the last
/// seven days, as small cards that scroll sideways. "See all" switches the
/// feed below to all communities sorted by Hot.
class _TrendingSection extends StatelessWidget {
  const _TrendingSection({
    required this.posts,
    required this.onOpen,
    required this.onSeeAll,
  });

  final List<Post> posts;
  final ValueChanged<Post> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.local_fire_department_rounded,
                color: p.upvote,
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Hot this week', style: context.text.sectionTitle),
              ),
              TextButton(onPressed: onSeeAll, child: const Text('See all')),
            ],
          ),
        ),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: posts.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpacing.md),
            itemBuilder: (BuildContext context, int index) {
              return _TrendingCard(
                key: ValueKey<String>('trending-${posts[index].id}'),
                rank: index + 1,
                post: posts[index],
                onTap: () => onOpen(posts[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// One post in "Hot this week": its rank, community, title, score and
/// number of comments.
class _TrendingCard extends StatelessWidget {
  const _TrendingCard({
    super.key,
    required this.rank,
    required this.post,
    required this.onTap,
  });

  final int rank;
  final Post post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppPalette p = context.palette;
    final String community =
        state.communityById(post.communityId)?.displayName ?? '';
    return SizedBox(
      width: 232,
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CommunityAvatar(
                      name: state.communityById(post.communityId)?.name ?? '',
                      radius: 10,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        community,
                        style: context.text.meta.copyWith(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '#$rank',
                      style: context.text.meta.copyWith(
                        color: p.upvote,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: Text(
                    post.title,
                    style: context.text.cardTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    // Read out once; the feed below has the same title.
                    semanticsLabel: 'Trending number $rank: ${post.title}',
                  ),
                ),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.arrow_upward_rounded,
                      size: 16,
                      color: p.textSecondary,
                    ),
                    const SizedBox(width: 2),
                    Text('${post.score}', style: context.text.meta),
                    const SizedBox(width: AppSpacing.md),
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 15,
                      color: p.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${state.commentCount(post.id)}',
                      style: context.text.meta,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sideways row of the communities the user joined, for quick access,
/// ending with an Explore bubble that opens the Communities tab.
class _CommunityStrip extends StatelessWidget {
  const _CommunityStrip({
    required this.communities,
    required this.onOpen,
    required this.onExplore,
  });

  final List<Community> communities;
  final ValueChanged<Community> onOpen;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: communities.length + 1,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.md),
        itemBuilder: (BuildContext context, int index) {
          if (index == communities.length) {
            return _Bubble(
              label: 'Explore',
              tooltip: 'Explore communities',
              onTap: onExplore,
              child: Icon(
                Icons.explore_outlined,
                color: context.palette.textSecondary,
              ),
            );
          }
          final Community community = communities[index];
          return _Bubble(
            label: community.name,
            tooltip: community.displayName,
            highlighted: true,
            onTap: () => onOpen(community),
            child: CommunityAvatar(
              name: community.name,
              radius: 27,
              ring: true,
            ),
          );
        },
      ),
    );
  }
}

/// One round entry of the community row with its name under it.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.label,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.highlighted = false,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  /// A [CommunityAvatar] for joined communities, or an icon.
  final Widget child;

  /// Joined communities bring their own ringed avatar; other entries get a
  /// plain round frame.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: 68,
          child: Column(
            children: <Widget>[
              if (highlighted)
                child
              else
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border),
                  ),
                  child: child,
                ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: context.text.meta.copyWith(color: p.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
