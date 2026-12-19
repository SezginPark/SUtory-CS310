import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/club_event.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../models/post_tag.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/share_links.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_card.dart';
import '../widgets/join_button.dart';
import '../widgets/load_error.dart';
import '../widgets/official_badge.dart';
import '../widgets/feed_filter_bar.dart';
import '../widgets/post_card.dart';
import '../widgets/private_badge.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';
import '../widgets/share_sheet.dart';
import 'communities_screen.dart';

/// The two parts of an official club's page.
enum _ClubTab { posts, events }

/// Wireframe 5 - Community Page. One community's description and posts,
/// with the same Sort dropdown as the Home Feed. The "+" button opens
/// Create Post with this community pre-selected. Official clubs also have
/// an Events tab.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.communityId,
    this.showEvents = false,
  });

  final String communityId;

  /// Opens an official club on its Events tab, e.g. from a notification.
  final bool showEvents;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  PostSort _sort = PostSort.newest;
  PostTag? _tag;
  late _ClubTab _clubTab = widget.showEvents ? _ClubTab.events : _ClubTab.posts;

  /// A tap on the bottom bar switches the tab and returns to the main app.
  void _onTabTapped(int index) {
    AppStateScope.read(context).selectTab(index);
    AppRoutes.backToMain(context);
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final Community? community = state.communityById(widget.communityId);

    if (community == null && state.communitiesStatus != LoadStatus.ready) {
      // Still loading from the database, or loading failed.
      return Scaffold(
        appBar: AppBar(title: const Text('Community')),
        body: state.communitiesStatus == LoadStatus.loading
            ? const LoadingIndicator()
            : Center(
                child: LoadError(
                  message:
                      state.communitiesError ?? 'Could not load communities.',
                  onRetry: state.reloadCommunities,
                ),
              ),
      );
    }

    if (community == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Community')),
        body: const Center(
          child: EmptyState(
            icon: Icons.groups_outlined,
            message: 'This community does not exist.',
          ),
        ),
      );
    }

    final bool showEvents =
        community.isOfficial &&
        community.canSeePosts &&
        _clubTab == _ClubTab.events;

    final List<Widget> items = <Widget>[
      _padded(
        _CommunityHeader(
          community: community,
          isAdmin: state.isAdminOf(community.id),
          onJoinPressed: () => toggleJoinWithFeedback(context, community.id),
        ),
      ),
      if (!community.canSeePosts)
        _LockedMessage(isRequested: community.isRequested)
      else if (!community.isJoined)
        _padded(
          _JoinToPostHint(
            onJoinPressed: () => toggleJoinWithFeedback(context, community.id),
          ),
        ),
      if (community.canSeePosts && community.isOfficial)
        _padded(
          SegmentedControl<_ClubTab>(
            value: _clubTab,
            onChanged: (_ClubTab tab) => setState(() => _clubTab = tab),
            options: const <SegmentOption<_ClubTab>>[
              SegmentOption<_ClubTab>(
                value: _ClubTab.posts,
                label: 'Posts',
                icon: Icons.article_outlined,
              ),
              SegmentOption<_ClubTab>(
                value: _ClubTab.events,
                label: 'Events',
                icon: Icons.event_outlined,
              ),
            ],
          ),
        ),
      if (showEvents)
        ..._eventItems(state, community)
      else if (community.canSeePosts)
        ..._postItems(state, community),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(community.displayName)),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView.separated(
            // No side padding, so the filter bar can scroll edge to edge.
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.fabClearance,
            ),
            itemCount: items.length,
            separatorBuilder: (BuildContext context, int index) {
              return const SizedBox(height: AppSpacing.md);
            },
            itemBuilder: (BuildContext context, int index) => items[index],
          ),
        ),
      ),
      floatingActionButton: _fab(state, community, showEvents),
      bottomNavigationBar: AppBottomNav(
        currentIndex: AppBottomNav.communitiesTab,
        onTap: _onTabTapped,
      ),
    );
  }

  /// "+" for a new post, or for a new event on the Events tab. Only admins
  /// can add events, so other members see no button there.
  Widget? _fab(AppState state, Community community, bool showEvents) {
    // Only members can post; others see a "Join to post" hint instead.
    if (!community.isJoined) return null;
    if (!showEvents) {
      return FloatingActionButton(
        heroTag: 'community-new-post',
        tooltip: 'New post in ${community.displayName}',
        onPressed: () {
          AppRoutes.openPostForm(context, communityId: community.id);
        },
        child: const Icon(Icons.add),
      );
    }
    if (!state.isAdminOf(community.id)) return null;
    return FloatingActionButton(
      heroTag: 'community-new-event',
      tooltip: 'New event',
      onPressed: () => AppRoutes.openEventForm(context, community.id),
      child: const Icon(Icons.add),
    );
  }

  /// Filter bar and the post cards (or an empty message).
  List<Widget> _postItems(AppState state, Community community) {
    final List<Post> posts = state.posts(
      communityId: community.id,
      sort: _sort,
      tag: _tag,
    );
    return <Widget>[
      FeedFilterBar(
        sort: _sort,
        onSortChanged: (PostSort sort) => setState(() => _sort = sort),
        tag: _tag,
        onTagChanged: (PostTag? tag) => setState(() => _tag = tag),
      ),
      if (posts.isEmpty)
        EmptyState(
          icon: Icons.forum_outlined,
          message: _tag != null
              ? 'No posts tagged "${_tag!.label}" here yet.'
              : community.isJoined
              ? 'No posts here yet. Tap + to write the first one.'
              : 'No posts here yet.',
        ),
      for (final Post post in posts)
        _padded(
          PostCard(
            key: ValueKey<String>(post.id),
            post: post,
            showCommunity: false,
            showPinned: true,
            onTap: () => AppRoutes.openPost(context, post.id),
          ),
        ),
    ];
  }

  /// The club's upcoming events (or an empty message).
  List<Widget> _eventItems(AppState state, Community community) {
    final List<ClubEvent> events = state.events(community.id);
    return <Widget>[
      if (events.isEmpty)
        const EmptyState(
          icon: Icons.event_outlined,
          message: 'No upcoming events yet.',
        ),
      for (final ClubEvent event in events)
        _padded(
          EventCard(
            key: ValueKey<String>(event.id),
            event: event,
            onGoingPressed: () => state.toggleGoing(event.id),
          ),
        ),
    ];
  }

  Widget _padded(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: child,
    );
  }
}

/// Card at the top of the community page: name, description, member count
/// and the Join / Joined button. Official clubs show a verified check and
/// their admins see an Admin label.
class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({
    required this.community,
    required this.isAdmin,
    required this.onJoinPressed,
  });

  final Community community;
  final bool isAdmin;
  final VoidCallback onJoinPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    community.displayName,
                    style: context.text.heading,
                  ),
                ),
                if (community.isOfficial) ...<Widget>[
                  const SizedBox(width: 6),
                  const OfficialBadge(size: 20),
                ],
                if (community.isPrivate) ...<Widget>[
                  const SizedBox(width: 6),
                  const PrivateBadge(size: 18),
                ],
              ],
            ),
            if (community.isOfficial) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                'Official club',
                style: context.text.meta.copyWith(
                  color: context.palette.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (community.isPrivate) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                'Private community',
                style: context.text.meta.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${community.description} · '
              '${Formatters.compactCount(community.memberCount)} members',
              style: context.text.meta,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                JoinButton(
                  isJoined: community.isJoined,
                  isPrivate: community.isPrivate,
                  isRequested: community.isRequested,
                  onPressed: onJoinPressed,
                ),
                _InviteButton(community: community),
                if (isAdmin) _MembersButton(community: community),
                if (isAdmin) const _AdminLabel(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of the posts of a private community the user is not in.
class _LockedMessage extends StatelessWidget {
  const _LockedMessage({required this.isRequested});

  final bool isRequested;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.lock_outline_rounded,
      message: isRequested
          ? 'Your request was sent. You will see the posts once an admin '
                'accepts it.'
          : 'This community is private. Tap Request to ask the admins to '
                'let you in.',
    );
  }
}

/// Shown above the posts of a public community the user has not joined:
/// they can read everything, but posting needs a membership.
class _JoinToPostHint extends StatelessWidget {
  const _JoinToPostHint({required this.onJoinPressed});

  final VoidCallback onJoinPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.edit_note_rounded, color: p.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Join this community to write posts here.',
              style: context.text.meta.copyWith(color: p.textPrimary),
            ),
          ),
          TextButton(onPressed: onJoinPressed, child: const Text('Join')),
        ],
      ),
    );
  }
}

/// Opens the share sheet with an invite link to the community. Anyone who
/// opens the link can join it.
class _InviteButton extends StatelessWidget {
  const _InviteButton({required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        textStyle: context.text.pill,
      ),
      onPressed: () => showShareSheet(
        context,
        title: 'Invite to ${community.displayName}',
        link: ShareLinks.invite(community.id),
        message: ShareLinks.inviteMessage(community),
      ),
      icon: const Icon(Icons.person_add_alt_rounded, size: 18),
      label: const Text('Invite'),
    );
  }
}

/// Opens the Members page. Shows how many join requests are waiting.
class _MembersButton extends StatelessWidget {
  const _MembersButton({required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    final int requests = community.requestIds.length;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        textStyle: context.text.pill,
      ),
      onPressed: () => AppRoutes.openMembers(context, community.id),
      icon: Badge(
        isLabelVisible: requests > 0,
        label: Text('$requests'),
        backgroundColor: context.palette.error,
        textColor: Colors.white,
        child: const Icon(Icons.manage_accounts_outlined, size: 18),
      ),
      label: const Text('Members'),
    );
  }
}

/// "You're an admin" label next to the Join button.
class _AdminLabel extends StatelessWidget {
  const _AdminLabel();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.shield_outlined, size: 16, color: p.textSecondary),
        const SizedBox(width: 4),
        Text("You're an admin", style: context.text.meta),
      ],
    );
  }
}
