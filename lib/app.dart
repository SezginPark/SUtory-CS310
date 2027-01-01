import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'app_routes.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'services/community_service.dart';
import 'services/image_service.dart';
import 'services/post_service.dart';
import 'services/push_service.dart';
import 'services/search_history_service.dart';
import 'services/user_service.dart';
import 'state/app_state.dart';
import 'state/auth_controller.dart';
import 'state/initial_data.dart';
import 'state/search_history.dart';
import 'state/settings_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/snowfall.dart';

/// Root widget of SUtory. It owns the shared [AppState], the login state
/// ([AuthController]) and the user's [SettingsController] and exposes them
/// to every screen.
class SutoryApp extends StatefulWidget {
  const SutoryApp({
    super.key,
    this.settings,
    this.authService,
    this.userService,
    this.postService,
    this.communityService,
    this.imageService,
    this.chatService,
    this.searchHistoryService,
    this.initialData,
  });

  /// Settings loaded in `main`. Tests leave it out and get the defaults.
  final SettingsController? settings;

  /// Login and profile services. The app uses Firebase; tests pass fakes
  /// so they run without a Firebase project.
  final AuthService? authService;
  final UserService? userService;

  /// Where posts and comments are saved. The app uses Firestore. Tests that
  /// pass a fake [authService] get no post service unless they pass one, so
  /// they keep running on their [initialData].
  final PostService? postService;

  /// Where communities and their members are saved. Like [postService],
  /// tests with a fake [authService] get none unless they pass one.
  final CommunityService? communityService;

  /// Picks photos for posts. The app opens the phone's gallery; tests pass
  /// a fake.
  final ImageService? imageService;

  /// Private messages. The app uses Firestore; tests get chats kept in
  /// memory unless they pass one.
  final ChatService? chatService;

  /// Where the recent searches are saved. The app uses Shared Preferences.
  final SearchHistoryService? searchHistoryService;

  /// Data the app starts with. The app starts empty and loads everything
  /// from Firestore after login; tests pass made-up data here.
  final InitialData? initialData;

  @override
  State<SutoryApp> createState() => _SutoryAppState();
}

class _SutoryAppState extends State<SutoryApp> {
  late final UserService _userService =
      widget.userService ?? FirestoreUserService();
  // Tests pass a fake authService and run without Firebase.
  late final bool _usesFirebase = widget.authService == null;
  late final AppState _appState = AppState(
    initialData: widget.initialData ?? const InitialData(),
    postService:
        widget.postService ?? (_usesFirebase ? FirestorePostService() : null),
    communityService:
        widget.communityService ??
        (_usesFirebase ? FirestoreCommunityService() : null),
    pushService: _usesFirebase
        ? FirebasePushService(onOpen: _openFromPush)
        : null,
    // Saved posts and "I'm going" are kept in the user's document. Tests
    // with a fake login keep them in memory.
    userService: _usesFirebase ? _userService : null,
    loadUser: _userService.getUser,
  );
  late final AuthController _auth = AuthController(
    authService: widget.authService ?? FirebaseAuthService(),
    userService: _userService,
  );
  late final SettingsController _settings =
      widget.settings ?? SettingsController();
  late final ImageService _imageService =
      widget.imageService ?? PhoneImageService();
  late final ChatService _chatService =
      widget.chatService ??
      (_usesFirebase ? FirestoreChatService() : LocalChatService());
  late final SearchHistory _searchHistory = SearchHistory(
    service: widget.searchHistoryService ?? const PrefsSearchHistoryService(),
  );

  /// Lets a tapped push notification open a screen from outside the
  /// widget tree.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  /// A tapped push notification opens its post and counts as read.
  void _openFromPush(String postId, String? notificationId) {
    if (notificationId != null) _appState.markNotificationRead(notificationId);
    final BuildContext? context = _navigatorKey.currentContext;
    if (context == null) return;
    AppRoutes.openPost(context, postId);
  }

  AuthStatus? _lastAuthStatus;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
  }

  /// A user banned while using the app is taken out of every screen to the
  /// ban screen (shown by the login route, see `AuthGate`).
  void _onAuthChanged() {
    final AuthStatus status = _auth.status;
    if (status == AuthStatus.banned && _lastAuthStatus == AuthStatus.signedIn) {
      _navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (Route<dynamic> route) => false,
      );
    }
    _lastAuthStatus = status;
    // Each user sees only their own recent searches; logging out hides
    // them.
    if (status == AuthStatus.signedIn) {
      unawaited(_searchHistory.loadFor(_auth.uid));
    } else if (status != AuthStatus.loading) {
      unawaited(_searchHistory.loadFor(null));
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _appState.dispose();
    _auth.dispose();
    _settings.dispose();
    _searchHistory.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthController>.value(value: _auth),
        Provider<ImageService>.value(value: _imageService),
        Provider<ChatService>.value(value: _chatService),
        // The main data (communities, posts, comments, events, chats...)
        // and the user's settings are shared with Provider too.
        ChangeNotifierProvider<AppState>.value(value: _appState),
        ChangeNotifierProvider<SettingsController>.value(value: _settings),
        ChangeNotifierProvider<SearchHistory>.value(value: _searchHistory),
      ],
      // Only the theme mode rebuilds MaterialApp, not every state change.
      child: ListenableBuilder(
        listenable: _settings,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: 'SUtory',
            debugShowCheckedModeBanner: false,
            // Christmas mode also dresses the app in red and pine
            // green.
            theme: _settings.snowEnabled
                ? AppTheme.christmasLight
                : AppTheme.light,
            darkTheme: _settings.snowEnabled
                ? AppTheme.christmasDark
                : AppTheme.dark,
            themeMode: _settings.themeMode,
            initialRoute: AppRoutes.login,
            routes: AppRoutes.routes,
            // The snow is drawn above every screen. It is skipped when
            // the phone asks for fewer animations.
            builder: (BuildContext context, Widget? child) {
              final bool showSnow =
                  _settings.snowEnabled &&
                  !MediaQuery.of(context).disableAnimations;
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[child!, if (showSnow) const Snowfall()],
              );
            },
          );
        },
      ),
    );
  }
}
