import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/club_event.dart';
import '../models/comment.dart';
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
import '../widgets/community_avatar.dart';
import '../widgets/create_sheet.dart';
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
/// with the same Sort dropdown as the Home Feed. Create in the bottom bar
/// opens Create Post with this community pre-selected. Official clubs also have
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
        state.canSeePostsIn(community) &&
        _clubTab == _ClubTab.events;

    const Widget gap = SizedBox(height: AppSpacing.md);
    final List<Widget> items = <Widget>[
      _CommunityHeader(
        community: community,
        isAdmin: state.isAdminOf(community.id),
        onJoinPressed: () => toggleJoinWithFeedback(context, community.id),
      ),
      gap,
      if (!state.canSeePostsIn(community))
        _LockedMessage(isRequested: community.isRequested)
      else if (!community.isJoined) ...<Widget>[
        _padded(
          _JoinToPostHint(
            onJoinPressed: () => toggleJoinWithFeedback(context, community.id),
          ),
        ),
        gap,
      ],
      if (state.canSeePostsIn(community) && community.isOfficial) ...<Widget>[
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
        gap,
      ],
      if (showEvents)
        ..._eventItems(state, community)
      else if (state.canSeePostsIn(community))
        ..._postItems(state, community),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(community.displayName)),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView.builder(
            // No side padding: the banner, the filter bar and the posts
            // run edge to edge.
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            itemCount: items.length,
            itemBuilder: (BuildContext context, int index) => items[index],
          ),
        ),
      ),
      // Create starts a post in this community when the user is a member.
      bottomNavigationBar: AppBottomNav(
        currentIndex: AppBottomNav.communitiesTab,
        onTap: _onTabTapped,
        onCreate: () => showCreateSheet(context, communityId: community.id),
      ),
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
      const SizedBox(height: AppSpacing.sm),
      Divider(color: context.palette.border, height: 1),
      if (posts.isEmpty)
        EmptyState(
          icon: Icons.forum_outlined,
          message: _tag != null
              ? 'No posts tagged "${_tag!.label}" here yet.'
              : community.isJoined
              ? 'No posts here yet. Tap Create to write the first one.'
              : 'No posts here yet.',
        ),
      for (final Post post in posts)
        PostCard(
          key: ValueKey<String>(post.id),
          post: post,
          showCommunity: false,
          showPinned: true,
          onTap: () => AppRoutes.openPost(context, post.id),
        ),
    ];
  }

  /// The club's upcoming events (or an empty message). Admins get a
  /// "New event" button on top.
  List<Widget> _eventItems(AppState state, Community community) {
    final List<ClubEvent> events = state.events(community.id);
    return <Widget>[
      if (state.isAdminOf(community.id))
        _padded(
          Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
              message: 'New event',
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => AppRoutes.openEventForm(context, community.id),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('New event'),
              ),
            ),
          ),
        ),
      if (events.isEmpty)
        const EmptyState(
          icon: Icons.event_outlined,
          message: 'No upcoming events yet.',
        ),
      for (final ClubEvent event in events)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: EventCard(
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

/// Top of the community page: a banner in the community's colour with its
/// avatar overlapping it, then name, description, member count and the
/// Join / Joined button. Official clubs show a verified check and their
/// admins see an Admin label.
class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({
    required this.community,
    required this.isAdmin,
    required this.onJoinPressed,
  });

  final Community community;
  final bool isAdmin;
  final VoidCallback onJoinPressed;

  static const double _bannerHeight = 88;
  static const double _avatarRadius = 34;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = CommunityAvatar.colorFor(community.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Container(
              height: _bannerHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color.lerp(color, Colors.white, 0.15)!,
                    color,
                    Color.lerp(color, Colors.black, 0.3)!,
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              bottom: -_avatarRadius,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.background,
                  shape: BoxShape.circle,
                ),
                child: CommunityAvatar(
                  name: community.name,
                  radius: _avatarRadius,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            _avatarRadius + AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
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
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: Formatters.compactCount(community.memberCount),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const TextSpan(text: ' members'),
                  ],
                ),
                style: context.text.meta,
              ),
              if (community.isOfficial) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  'Official club',
                  style: context.text.meta.copyWith(
                    color: p.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (community.isPrivate) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  'Private community',
                  style: context.text.meta.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                community.description,
                style: context.text.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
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
                  if (isAdmin) _ReportsButton(community: community),
                  if (isAdmin) const _AdminLabel(),
                ],
              ),
            ],
          ),
        ),
      ],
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

/// Opens Reported content, for the admins. Shows how many reported posts
/// and comments are waiting.
class _ReportsButton extends StatelessWidget {
  const _ReportsButton({required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    final ({List<Post> posts, List<Comment> comments}) reported =
        AppStateScope.of(context).reportedContentIn(community.id);
    final int count = reported.posts.length + reported.comments.length;
    // Only an icon, so the buttons still fit in one row on small phones.
    return IconButton.outlined(
      tooltip: 'Reports',
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      padding: EdgeInsets.zero,
      onPressed: () => AppRoutes.openReportedContent(context, community.id),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: context.palette.error,
        textColor: Colors.white,
        child: const Icon(Icons.flag_outlined, size: 18),
      ),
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
