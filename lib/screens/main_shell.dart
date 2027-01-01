import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../models/chat.dart';
import '../models/community.dart';
import '../services/chat_service.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../state/settings_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_search_field.dart';
import '../widgets/christmas_decorations.dart';
import '../widgets/create_sheet.dart';
import '../widgets/dialogs/join_with_link_dialog.dart';
import '../state/auth_controller.dart';
import '../state/search_history.dart';
import 'admin_screen.dart';
import 'banned_screen.dart';
import 'communities_screen.dart';
import 'home_feed_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

/// The main app after login: the app bar with the logo, the search box
/// and the notification bell, the three tabs and the bottom navigation
/// bar.
///
/// Tapping the search box switches to search mode: the logo turns into a
/// back arrow and the results replace the current tab, without leaving
/// it. The back arrow, the system back button or a tab closes the search.
/// The selected tab lives in [AppState], so other screens can switch tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus && !_isSearching) {
        setState(() => _isSearching = true);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _searchController.clear();
    _searchFocus.unfocus();
    setState(() => _isSearching = false);
  }

  /// A recent search was tapped: search for it again.
  void _searchAgain(String query) {
    _searchController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    context.read<SearchHistory>().add(query);
    setState(() {});
  }

  void _onTabTapped(int index) {
    if (_isSearching) _closeSearch();
    AppStateScope.read(context).selectTab(index);
  }

  /// Link icon on the Communities tab: paste an invite link, join that
  /// community and open its page. A private community gets a join request
  /// instead.
  Future<void> _joinWithLink() async {
    final String? communityId = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => const JoinWithLinkDialog(),
    );
    if (communityId == null || !mounted) return;
    final AppState state = AppStateScope.read(context);
    final Community? community = state.communityById(communityId);
    if (community == null) return;
    final String name = community.displayName;
    String message;
    Future<String?>? saving;
    if (community.isJoined) {
      message = "You're already in $name";
    } else if (community.isPrivate) {
      if (!community.isRequested) saving = state.toggleJoin(communityId);
      message = 'Request sent to $name';
    } else {
      saving = state.toggleJoin(communityId);
      message = 'You joined $name';
    }
    // If saving the join failed, say so instead.
    final String? error = saving == null ? null : await saving;
    if (!mounted) return;
    if (error != null) message = error;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
    AppRoutes.openCommunity(context, communityId);
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final int index = state.tabIndex;
    final bool christmas = SettingsScope.of(context).snowEnabled;

    // Banned while using the app: only Log out is left.
    if (state.isBanned(state.currentUserId) && !state.isModerator) {
      return BannedScreen(
        onLogOut: () async {
          await context.read<AuthController>().signOut();
          if (context.mounted) AppRoutes.logOut(context);
        },
      );
    }

    return PopScope(
      // While searching, the back button only closes the search.
      canPop: !_isSearching,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _closeSearch();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: _isSearching ? 0 : AppSpacing.lg,
          leading: _isSearching
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Close search',
                  onPressed: _closeSearch,
                )
              : null,
          title: Padding(
            padding: EdgeInsets.only(right: _isSearching ? AppSpacing.lg : 0),
            child: Row(
              children: <Widget>[
                if (!_isSearching) ...<Widget>[
                  if (christmas)
                    const Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        AppLogo(size: 32),
                        Positioned(top: -11, right: -9, child: SantaHat()),
                      ],
                    )
                  else
                    const AppLogo(size: 32),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: AppSearchField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    onChanged: (String value) => setState(() {}),
                    onSubmitted: (String value) =>
                        context.read<SearchHistory>().add(value),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            if (!_isSearching) _MessagesButton(userId: state.currentUser.id),
            if (!_isSearching)
              _NotificationBell(
                unread: state.unreadNotificationCount,
                onPressed: () => AppRoutes.openNotifications(context),
              ),
            if (!_isSearching && index == AppBottomNav.communitiesTab)
              IconButton(
                icon: const Icon(Icons.add_link_rounded),
                tooltip: 'Join with a link',
                onPressed: _joinWithLink,
              ),
            if (!_isSearching && index == AppBottomNav.profileTab)
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Settings',
                onPressed: () => AppRoutes.openSettings(context),
              ),
          ],
          // Christmas mode hangs a string of lights under the app bar.
          bottom: christmas
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(ChristmasLights.height),
                  child: ChristmasLights(),
                )
              : null,
        ),
        // IndexedStack keeps every tab alive, so scroll positions are not
        // lost when switching tabs or opening the search.
        body: SafeArea(
          child: IndexedStack(
            index: _isSearching ? 3 : index,
            children: <Widget>[
              // The admin's Home is the Admin panel with the reports.
              if (state.isModerator)
                const AdminScreen()
              else
                const HomeFeedScreen(),
              const CommunitiesScreen(),
              const ProfileScreen(),
              SearchScreen(
                query: _searchController.text,
                onSearchAgain: _searchAgain,
              ),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: index,
          onTap: _onTabTapped,
          onCreate: () => showCreateSheet(context),
        ),
      ),
    );
  }
}

/// The bell in the app bar, with the number of unread notifications in a
/// small red badge. More than nine shows as "9+".
class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.unread, required this.onPressed});

  final int unread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        backgroundColor: context.palette.error,
        textColor: Colors.white,
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}

/// The chat icon in the app bar, with a dot when a chat has a message the
/// user has not read.
class _MessagesButton extends StatefulWidget {
  const _MessagesButton({required this.userId});

  final String userId;

  @override
  State<_MessagesButton> createState() => _MessagesButtonState();
}

class _MessagesButtonState extends State<_MessagesButton> {
  Stream<List<Conversation>>? _chats;
  String? _watching;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _watch();
  }

  @override
  void didUpdateWidget(_MessagesButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watch();
  }

  /// Watches the chats again only when another user logs in.
  void _watch() {
    if (_watching == widget.userId) return;
    _watching = widget.userId;
    _chats = context.read<ChatService>().watchConversations(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Conversation>>(
      stream: _chats,
      builder:
          (BuildContext context, AsyncSnapshot<List<Conversation>> snapshot) {
            final int unread = (snapshot.data ?? const <Conversation>[])
                .where(
                  (Conversation chat) =>
                      chat.isUnreadFor(widget.userId) &&
                      !AppStateScope.of(
                        context,
                      ).isBlocked(chat.otherUserId(widget.userId)),
                )
                .length;
            return IconButton(
              tooltip: 'Messages',
              onPressed: () => AppRoutes.openMessages(context),
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text(unread > 9 ? '9+' : '$unread'),
                backgroundColor: context.palette.error,
                textColor: Colors.white,
                child: const Icon(Icons.forum_outlined),
              ),
            );
          },
    );
  }
}
