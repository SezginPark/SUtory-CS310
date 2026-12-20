import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_theme.dart';

/// The bottom navigation bar: Home, Communities, Create and Profile, like
/// the Reddit app. Create is not a tab: it opens the create sheet (a new
/// post or a new community) through [onCreate]. Search is the search box
/// at the top of the main shell. Used by the main shell and by the
/// community page.
///
/// For the app moderators the first tab is the Admin panel instead of
/// Home, with the number of open reports in a red badge.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onCreate,
  });

  /// Tab numbers, as used by `AppState.tabIndex`.
  static const int homeTab = 0;
  static const int communitiesTab = 1;
  static const int profileTab = 2;

  /// Position of the Create button in the bar.
  static const int _createItem = 2;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;

  static Widget _withBadge(BuildContext context, Widget icon, int count) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 9 ? '9+' : '$count'),
      backgroundColor: context.palette.error,
      textColor: Colors.white,
      child: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final int reports = state.isModerator ? state.moderationQueue.length : 0;
    final int selectedItem = currentIndex >= _createItem
        ? currentIndex + 1
        : currentIndex;
    return DecoratedBox(
      // Drawn on top of the bar, otherwise the bar would cover the line.
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: selectedItem,
        onTap: (int item) {
          if (item == _createItem) {
            onCreate();
          } else {
            onTap(item > _createItem ? item - 1 : item);
          }
        },
        items: <BottomNavigationBarItem>[
          if (state.isModerator)
            BottomNavigationBarItem(
              icon: _withBadge(
                context,
                const Icon(Icons.admin_panel_settings_outlined),
                reports,
              ),
              activeIcon: _withBadge(
                context,
                const Icon(Icons.admin_panel_settings_rounded),
                reports,
              ),
              label: 'Admin',
            )
          else
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups_rounded),
            label: 'Communities',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline_rounded),
            label: 'Create',
            tooltip: 'Create',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
