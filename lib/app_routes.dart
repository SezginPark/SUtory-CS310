import 'package:flutter/material.dart';

import 'screens/auth_gate.dart';
import 'screens/blocked_users_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/community_form_screen.dart';
import 'screens/community_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/event_form_screen.dart';
import 'screens/main_shell.dart';
import 'screens/members_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/moderation_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/post_detail_screen.dart';
import 'screens/post_form_screen.dart';
import 'screens/reported_content_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/user_profile_screen.dart';
import 'state/app_state.dart';
import 'state/app_state_scope.dart';
import 'widgets/app_bottom_nav.dart';

/// All navigation of the app in one place.
///
/// The three top-level screens are named routes. Screens that need an
/// argument (a post or a community) are opened with the helper methods.
class AppRoutes {
  AppRoutes._();

  /// First screen: the [AuthGate], which shows Login when nobody is
  /// signed in.
  static const String login = '/';
  static const String signUp = '/signup';

  /// The main app: Home, Communities, Search and Profile tabs.
  static const String main = '/main';

  static Map<String, WidgetBuilder> get routes {
    return <String, WidgetBuilder>{
      login: (BuildContext context) => const AuthGate(),
      signUp: (BuildContext context) => const SignUpScreen(),
      main: (BuildContext context) => const MainShell(),
    };
  }

  /// Home Feed / Community Page / Search / Profile -> Post Detail.
  static Future<void> openPost(BuildContext context, String postId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => PostDetailScreen(postId: postId),
      ),
    );
  }

  /// Username on a post or comment -> that user's profile. The current
  /// user's own name goes to the Profile tab instead.
  static Future<void> openUser(BuildContext context, String userId) async {
    final AppState state = AppStateScope.read(context);
    if (userId == state.currentUser.id) {
      state.selectTab(AppBottomNav.profileTab);
      backToMain(context);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => UserProfileScreen(userId: userId),
      ),
    );
  }

  /// Communities / Search -> Community Page. An event notification passes
  /// [showEvents] to open an official club on its Events tab.
  static Future<void> openCommunity(
    BuildContext context,
    String communityId, {
    bool showEvents = false,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return CommunityScreen(
            communityId: communityId,
            showEvents: showEvents,
          );
        },
      ),
    );
  }

  /// Community page -> Reports (admins only).
  static Future<void> openReportedContent(
    BuildContext context,
    String communityId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            ReportedContentScreen(communityId: communityId),
      ),
    );
  }

  /// "Members" on a community page -> join requests and roles (admins).
  static Future<void> openMembers(BuildContext context, String communityId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return MembersScreen(communityId: communityId);
        },
      ),
    );
  }

  /// Bell in the app bar -> Notifications.
  static Future<void> openNotifications(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const NotificationsScreen(),
      ),
    );
  }

  /// Settings -> Blocked users.
  static Future<void> openBlockedUsers(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const BlockedUsersScreen(),
      ),
    );
  }

  /// Settings -> Moderation (app moderators only).
  static Future<void> openModeration(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const ModerationScreen(),
      ),
    );
  }

  /// Profile tab -> Edit profile: photo and bio.
  static Future<void> openEditProfile(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const EditProfileScreen(),
      ),
    );
  }

  /// The chat icon in the app bar -> the user's private chats.
  static Future<void> openMessages(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const MessagesScreen(),
      ),
    );
  }

  /// The private chat with [userId], from Messages or the Message button
  /// on their profile.
  static Future<void> openChat(BuildContext context, String userId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ChatScreen(otherUserId: userId),
      ),
    );
  }

  /// Settings -> Notifications, or the gear on the Notifications page.
  static Future<void> openNotificationSettings(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const NotificationSettingsScreen(),
      ),
    );
  }

  /// "+" button -> Create Post. Pass [communityId] to pre-select a
  /// community, or [editPostId] to edit an existing post instead.
  static Future<void> openPostForm(
    BuildContext context, {
    String? communityId,
    String? editPostId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return PostFormScreen(
            initialCommunityId: communityId,
            editPostId: editPostId,
          );
        },
      ),
    );
  }

  /// "+" on the Communities tab -> New Community.
  static Future<void> openCommunityForm(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const CommunityFormScreen(),
      ),
    );
  }

  /// "+" on the Events tab of a club -> New Event (admins only).
  static Future<void> openEventForm(BuildContext context, String communityId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EventFormScreen(communityId: communityId);
        },
      ),
    );
  }

  /// Gear icon on the Profile tab -> Settings.
  static Future<void> openSettings(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SettingsScreen(),
      ),
    );
  }

  /// Closes every screen above the main tabs.
  static void backToMain(BuildContext context) {
    Navigator.of(context).popUntil(ModalRoute.withName(main));
  }

  /// Log out -> Login. Removes every other screen from the stack.
  static void logOut(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      login,
      (Route<dynamic> route) => false,
    );
  }
}
