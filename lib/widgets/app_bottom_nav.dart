import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The bottom navigation bar: Home, Communities, Create and Profile, like
/// the Reddit app. Create is not a tab: it opens the create sheet (a new
/// post or a new community) through [onCreate]. Search is the search box
/// at the top of the main shell. Used by the main shell and by the
/// community page.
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

  @override
  Widget build(BuildContext context) {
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
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups_rounded),
            label: 'Communities',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline_rounded),
            label: 'Create',
            tooltip: 'Create',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
