import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/app.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/screens/community_screen.dart';
import 'package:sutory/screens/notification_settings_screen.dart';
import 'package:sutory/screens/notifications_screen.dart';
import 'package:sutory/screens/post_detail_screen.dart';
import 'package:sutory/screens/user_profile_screen.dart';
import 'package:sutory/services/chat_service.dart';
import 'package:sutory/state/app_state.dart';
import 'package:sutory/state/settings_controller.dart';
import 'package:sutory/widgets/alumni_badge.dart';
import 'package:sutory/widgets/community_tile.dart';
import 'package:sutory/widgets/event_card.dart';
import 'package:sutory/widgets/official_badge.dart';
import 'package:sutory/widgets/pill_dropdown.dart';
import 'package:sutory/widgets/pill_tabs.dart';
import 'package:sutory/widgets/tag_chip.dart';
import 'package:sutory/widgets/post_card.dart';
import 'package:sutory/widgets/private_badge.dart';
import 'package:sutory/widgets/segmented_control.dart';
import 'package:sutory/widgets/snowfall.dart';

import 'fakes/sample_data.dart';
import 'fakes/fake_auth.dart';
import 'fakes/fake_community.dart';
import 'fakes/fake_image_service.dart';

/// The app with fake login services, so tests run without Firebase. The
/// account used by [logIn] already has a profile named night_owl, like the
/// placeholder user in the sample data.
SutoryApp testApp({
  SettingsController? settings,
  FakeCommunityService? communityService,
  FakeImageService? imageService,
  ChatService? chatService,
  FakeAuthService? authService,
}) {
  return SutoryApp(
    initialData: SampleData.data(),
    settings: settings,
    communityService: communityService,
    chatService: chatService,
    imageService: imageService ?? FakeImageService(),
    authService: authService ?? FakeAuthService(),
    userService: FakeUserService(<AppUser>[
      AppUser(
        id: fakeUid('student@sabanciuniv.edu'),
        username: 'night_owl',
        email: 'student@sabanciuniv.edu',
        joinedAt: DateTime(2026, 10, 5),
      ),
    ]),
  );
}

/// Starts the app on a phone-sized screen.
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  FakeCommunityService? communityService,
  FakeImageService? imageService,
  ChatService? chatService,
  FakeAuthService? authService,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      communityService: communityService,
      imageService: imageService,
      chatService: chatService,
      authService: authService,
    ),
  );
  await tester.pumpAndSettle();
}

/// Answers the phone's share menu in tests and returns the texts sent to
/// it.
List<String> mockShareMenu(WidgetTester tester) {
  const MethodChannel channel = MethodChannel(
    'dev.fluttercommunity.plus/share',
  );
  final List<String> texts = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    MethodCall call,
  ) async {
    texts.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    return 'dev.fluttercommunity.plus/share/success';
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  return texts;
}

/// Catches what is copied to the clipboard in tests.
List<String> mockClipboard(WidgetTester tester) {
  final List<String> texts = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        texts.add((call.arguments as Map<Object?, Object?>)['text']! as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return texts;
}

/// Fills the login form with valid values and opens the Home Feed.
Future<void> logIn(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'student@sabanciuniv.edu',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
  await tester.tap(find.text('Log In'));
  await tester.pumpAndSettle();
}

/// Switches the Home Feed from the user's communities to all communities,
/// so posts from communities the user has not joined are shown too.
Future<void> showAllCommunities(WidgetTester tester) async {
  // The greeting and "Hot this week" sit above the filter bar, so on a
  // small screen it has to be scrolled into view first.
  await tester.ensureVisible(find.byTooltip('Feed options'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Feed options'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('All communities').last);
  await tester.pumpAndSettle();
}

/// The search box in the app bar of the main shell.
final Finder searchField = find.widgetWithText(TextField, 'Search SUtory');

/// A segment of the Posts / Comments switch on the profile.
Finder profileTab(String label) => find.descendant(
  of: find.byType(SegmentedControl<int>),
  matching: find.text(label),
);

/// A segment of the Posts / Events switch on an official club's page.
Finder clubTab(String label) => find.descendant(
  of: find.byWidgetPredicate((Widget w) => w is SegmentedControl),
  matching: find.text(label),
);

/// Scrolls the visible list until [finder] is built and on screen. Lists
/// build their items lazily, so widgets below the fold cannot be found
/// before scrolling.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Opens Post Detail by tapping the post's title. The card first waits to
/// see whether a second tap follows (double tap upvotes), so the test waits
/// for that too.
Future<void> openPost(WidgetTester tester, String title) async {
  // The title may also be in "Hot this week"; use the post card.
  final Finder card = find
      .descendant(of: find.byType(PostCard), matching: find.text(title))
      .first;
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pump(kDoubleTapTimeout);
  await tester.pumpAndSettle();
}

/// Taps a community or username inside the meta line of a post or
/// comment. Only that part of the line is a link.
Future<void> tapName(
  WidgetTester tester,
  String name, {
  bool last = false,
}) async {
  final FinderBase<TextRangeContext> ranges = find.textRange.ofSubstring(name);
  await tester.tapOnText(last ? ranges.last : ranges.first);
  await tester.pumpAndSettle();
}

/// Opens the "⋯" menu of a post (the first one, or the one in [card]) and
/// taps [action] in it, e.g. Pin, Edit, Delete or Report.
Future<void> postMenu(
  WidgetTester tester,
  String action, {
  Finder? card,
}) async {
  final Finder button = card == null
      ? find.byTooltip('More options').first
      : find.descendant(of: card, matching: find.byTooltip('More options'));
  await tapVisible(tester, button);
  await tester.tap(find.text(action).last);
  await tester.pumpAndSettle();
}

/// Opens the post form from Create in the bottom bar.
Future<void> openCreatePostForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Create'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Post').last);
  await tester.pumpAndSettle();
}

/// Taps [finder] twice quickly.
Future<void> doubleTap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view, taps it and waits for animations.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  // Settings are saved with shared_preferences, which needs a fake
  // storage in tests.
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('login shows inline errors, then opens the Home Feed', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.text('University email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'me@gmail.com');
    await tester.pumpAndSettle();
    expect(find.text('Use your Sabancı University email'), findsOneWidget);

    await logIn(tester);
    expect(find.byType(PostCard), findsWidgets);
    // The feed starts with the user's communities, so Marketplace posts by
    // others are not shown.
    expect(find.text('Anyone selling a used calculator?'), findsNothing);
  });

  testWidgets('wrong password shows a message and stays on Login', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@sabanciuniv.edu',
    );
    await tester.enterText(find.byType(TextFormField).at(1), fakeWrongPassword);
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.byType(PostCard), findsNothing);
  });

  testWidgets('home feed switches between joined and all communities', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    expect(find.text('Your communities'), findsOneWidget);
    expect(find.text('Free concert tonight?'), findsNothing);

    await showAllCommunities(tester);
    expect(find.text('All communities'), findsOneWidget);
    expect(find.text('Anyone selling a used calculator?'), findsOneWidget);
  });

  testWidgets('sign up validates fields and confirms with a dialog', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ab');
    await tester.enterText(find.byType(TextFormField).at(1), 'ab@gmail.com');
    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await tester.enterText(find.byType(TextFormField).at(3), '654321');
    await tapVisible(tester, find.text('Sign Up'));
    expect(find.text('Username must be at least 3 characters'), findsOneWidget);
    expect(find.text('Use your Sabancı University email'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'new_student');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'new.student@sabanciuniv.edu',
    );
    await tester.enterText(find.byType(TextFormField).at(3), '123456');
    await tapVisible(tester, find.text('Sign Up'));
    expect(find.text('Account created'), findsOneWidget);

    // The new account must verify its email before it can use the app.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);

    await tester.tap(find.text("I've verified my email"));
    await tester.pumpAndSettle();
    expect(find.byType(PostCard), findsWidgets);
  });

  testWidgets('signing up with an alumni email adds the badge', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'class_of_24');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'grad@alumni.sabanciuniv.edu',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await tester.enterText(find.byType(TextFormField).at(3), '123456');
    await tapVisible(tester, find.text('Sign Up'));
    expect(find.textContaining('Alumni badge'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("I've verified my email"));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('@class_of_24'), findsOneWidget);
    expect(find.byType(AlumniBadge), findsWidgets);
  });

  testWidgets('posts of alumni show the badge, others do not', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    final Finder alumniPost = find.widgetWithText(
      PostCard,
      'MATH201 midterm tips',
    );
    await scrollTo(tester, alumniPost);
    expect(
      find.descendant(of: alumniPost, matching: find.byType(AlumniBadge)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(PostCard, 'CS310 Step 2 questions'),
        matching: find.byType(AlumniBadge),
      ),
      findsNothing,
    );
  });

  testWidgets('official clubs show a check and admins see a label', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('su/Film Club'));
    expect(find.byType(OfficialBadge), findsNWidgets(2));

    await tester.tap(find.text('su/Robotics Club'));
    await tester.pumpAndSettle();
    expect(find.text('Official club'), findsOneWidget);
    expect(find.text("You're an admin"), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('su/Film Club'));
    await tester.pumpAndSettle();
    expect(find.text('Official club'), findsOneWidget);
    expect(find.text("You're an admin"), findsNothing);
  });

  testWidgets('club admins can pin and unpin posts', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('su/Robotics Club'));
    await tester.pumpAndSettle();

    final Finder welcome = find.widgetWithText(
      PostCard,
      'Welcome! Read this before the first meeting',
    );
    await scrollTo(tester, welcome);
    expect(
      find.descendant(of: welcome, matching: find.text('Pinned by admins')),
      findsOneWidget,
    );

    await postMenu(tester, 'Unpin', card: welcome);
    expect(find.text('Pinned by admins'), findsNothing);
    await tapVisible(
      tester,
      find.descendant(of: welcome, matching: find.byTooltip('More options')),
    );
    expect(find.text('Pin'), findsOneWidget);
  });

  testWidgets('official clubs list their events', (WidgetTester tester) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('su/Robotics Club'));
    await tester.pumpAndSettle();

    await tapVisible(tester, clubTab('Events'));
    expect(find.text('Intro to Arduino workshop'), findsOneWidget);
    expect(find.text('23 going'), findsOneWidget);

    await tapVisible(tester, find.text("I'm going").first);
    expect(find.text('Going'), findsOneWidget);
    expect(find.text('24 going'), findsOneWidget);

    await tapVisible(tester, find.text('Going'));
    expect(find.text('23 going'), findsOneWidget);

    await tapVisible(tester, clubTab('Posts'));
    expect(find.text('Intro to Arduino workshop'), findsNothing);
  });

  testWidgets('club admins can create an event', (WidgetTester tester) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('su/Robotics Club'));
    await tester.pumpAndSettle();
    await tapVisible(tester, clubTab('Events'));

    await tester.tap(find.byTooltip('New event'));
    await tester.pumpAndSettle();
    expect(find.text('New Event'), findsOneWidget);

    await tapVisible(tester, find.text('Create event'));
    expect(find.text('Title is required'), findsOneWidget);
    expect(find.text('Place is required'), findsOneWidget);
    expect(find.text('Pick a date and time'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Soldering basics',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'FENS G032');
    await tapVisible(tester, find.text('Pick a date'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a date and time'), findsOneWidget);
    await tapVisible(tester, find.text('Pick a time'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a date and time'), findsNothing);
    expect(find.text('18:00'), findsOneWidget);

    await tapVisible(tester, find.text('Create event'));
    expect(find.text('Event created'), findsOneWidget);
    expect(find.text('Soldering basics'), findsOneWidget);
    expect(find.textContaining('FENS G032'), findsOneWidget);
  });

  testWidgets('members who are not admins cannot add events', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('su/Film Club'));
    await tester.tap(find.text('su/Film Club'));
    await tester.pumpAndSettle();
    // Not a member yet, so a hint asks to join.
    expect(
      find.text('Join this community to write posts here.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Join').first);
    expect(find.text('Join this community to write posts here.'), findsNothing);

    await tapVisible(tester, clubTab('Events'));
    expect(find.text('Sci-fi movie night'), findsOneWidget);
    expect(find.byTooltip('New event'), findsNothing);
  });

  testWidgets('bottom navigation switches between the three tabs', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    // Search is no longer a tab, it is always at the top.
    expect(find.text('Search'), findsNothing);
    expect(searchField, findsOneWidget);

    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    expect(find.text('su/Courses'), findsOneWidget);
    expect(searchField, findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('@night_owl'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('search box in the app bar shows results in place', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();

    // Tapping the box opens the search on top of the current tab.
    await tester.tap(searchField);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close search'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'cs310');
    await tester.pumpAndSettle();
    expect(find.text('Best CS310 resources?'), findsOneWidget);
    expect(find.text('Selling my CS201 textbook'), findsNothing);

    // The Communities filter hides the posts.
    await tester.tap(
      find.descendant(
        of: find.byType(PillTabs),
        matching: find.text('Communities'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Best CS310 resources?'), findsNothing);
    expect(find.text('No results for "cs310".'), findsOneWidget);

    // Closing the search goes back to the tab that was open.
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close search'), findsNothing);
    expect(find.text('su/Courses'), findsOneWidget);

    // The system back button also closes the search first.
    await tester.tap(searchField);
    await tester.pumpAndSettle();
    final NavigatorState navigator = tester.state(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close search'), findsNothing);
    expect(searchField, findsOneWidget);
  });

  testWidgets('recent searches are listed and can be searched again', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    await tester.tap(searchField);
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsNothing);

    // Pressing the keyboard's search key remembers the search.
    await tester.enterText(find.byType(TextField), 'cs310');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    // With the box empty again, the search is listed.
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsOneWidget);
    expect(find.text('cs310'), findsOneWidget);

    // Tapping it searches again.
    await tester.tap(find.text('cs310'));
    await tester.pumpAndSettle();
    expect(find.text('Best CS310 resources?'), findsOneWidget);
    expect(find.text('Recent searches'), findsNothing);

    // The x takes it off the list.
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove from recent searches'));
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsNothing);
  });

  testWidgets('Christmas mode can be turned on and off in settings', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(Snowfall), findsNothing);

    await tester.tap(find.text('Christmas mode'));
    // The snow keeps moving, so pump some frames instead of settling.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Snowfall), findsOneWidget);

    // The snow does not catch taps: the switch still works through it.
    await tester.tap(find.text('Christmas mode'));
    await tester.pumpAndSettle();
    expect(find.byType(Snowfall), findsNothing);
  });

  testWidgets('no snow when the phone asks for fewer animations', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      testApp(settings: SettingsController(snowEnabled: true)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Snowfall), findsNothing);
  });

  testWidgets('settings switch between light and dark theme', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    ThemeMode themeMode() {
      return tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    }

    expect(themeMode(), ThemeMode.system);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeMode(), ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(themeMode(), ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.light,
    );

    // Log out from Settings goes back to the login screen.
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets('create post: inline errors, confirmation, new card on Home', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    await openCreatePostForm(tester);
    expect(find.text('New Post'), findsOneWidget);

    await tapVisible(tester, find.text('Post'));
    expect(find.text('Please choose a community'), findsOneWidget);
    expect(find.text('Title is required'), findsOneWidget);
    expect(find.text('Content is required'), findsOneWidget);

    await tapVisible(tester, find.text('Choose a community'));
    await tester.tap(find.text('su/Dorms').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(ChoicePill, 'Question'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Widget test post',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'This post was written by a widget test.',
    );
    await tapVisible(tester, find.text('Post'));
    expect(find.text('Post published'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Widget test post'), findsOneWidget);
    // The new card shows the chosen tag.
    expect(
      find.descendant(
        of: find.widgetWithText(PostCard, 'Widget test post'),
        matching: find.widgetWithText(TagChip, 'Question'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('create post with a poll checks the options', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await openCreatePostForm(tester);

    await tapVisible(tester, find.text('Choose a community'));
    await tester.tap(find.text('su/Dorms').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Movie night this week?',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Pick the day that works best for you.',
    );

    await tapVisible(tester, find.text('Add poll'));
    expect(find.text('Option 1'), findsOneWidget);
    expect(find.text('Option 2'), findsOneWidget);

    await tapVisible(tester, find.text('Post'));
    expect(find.text('Option cannot be empty'), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).at(2), 'Friday');
    await tester.enterText(find.byType(TextFormField).at(3), 'friday');
    await tester.pumpAndSettle();
    expect(find.text('Options must be different'), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).at(3), 'Saturday');
    await tapVisible(tester, find.text('Add option'));
    await tester.enterText(find.byType(TextFormField).at(4), 'Sunday');
    await tapVisible(tester, find.text('Post'));
    expect(find.text('Post published'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Movie night this week?'), findsOneWidget);
    expect(find.text('Saturday'), findsOneWidget);
    expect(find.text('0 votes'), findsOneWidget);
  });

  testWidgets('home shows a greeting and the joined communities', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    expect(find.textContaining('Good '), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    // Joined communities are in the row, others are not.
    expect(find.byTooltip('su/Dorms'), findsOneWidget);
    expect(find.byTooltip('su/Marketplace'), findsNothing);

    await tester.tap(find.byTooltip('su/Dorms'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityScreen), findsOneWidget);
  });

  testWidgets('a student creates a community and becomes its admin', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New community'));
    await tester.pumpAndSettle();
    expect(find.text('New Community'), findsOneWidget);

    await tapVisible(tester, find.text('Create community'));
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Description is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'courses');
    await tester.pumpAndSettle();
    expect(find.text('This name is already taken'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Photography');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Share your best campus photos',
    );
    await tester.pumpAndSettle();
    expect(find.text('su/Photography'), findsOneWidget);
    await tapVisible(tester, find.text('Create community'));
    expect(find.text('Community created'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityScreen), findsOneWidget);
    expect(find.text("You're an admin"), findsOneWidget);
    // Members can post right away: Create opens the form with the new
    // community already chosen.
    await openCreatePostForm(tester);
    expect(find.text('New Post'), findsOneWidget);
    expect(find.text('su/Photography'), findsOneWidget);
  });

  testWidgets('See all in Hot this week sorts the feed by Hot', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    expect(find.text('Hot this week'), findsOneWidget);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Sort options'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(PillDropdown<PostSort>),
        matching: find.textContaining('Hot'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('feed can be filtered by tag', (WidgetTester tester) async {
    await pumpApp(tester);
    await logIn(tester);
    await showAllCommunities(tester);
    expect(find.text('Anyone selling a used calculator?'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(ChoicePill, 'For sale'));
    expect(find.text('Selling my CS201 textbook'), findsOneWidget);
    expect(find.text('Anyone selling a used calculator?'), findsNothing);

    await tapVisible(tester, find.widgetWithText(ChoicePill, 'Events'));
    expect(find.text('Free concert tonight?'), findsOneWidget);
    expect(find.text('Selling my CS201 textbook'), findsNothing);

    await tapVisible(tester, find.widgetWithText(ChoicePill, 'All'));
    expect(find.text('Anyone selling a used calculator?'), findsOneWidget);
  });

  testWidgets('poll shows results after voting and the vote can be undone', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    final Finder option = find.text('Only during finals weeks');
    await scrollTo(tester, option);
    expect(find.text('90 votes'), findsOneWidget);
    expect(find.text('35%'), findsNothing);

    await tapVisible(tester, option);
    expect(find.text('35%'), findsOneWidget);
    expect(find.text('46%'), findsOneWidget);
    expect(find.text('91 votes · You voted'), findsOneWidget);

    // Tapping the same option again takes the vote back.
    await tapVisible(tester, option);
    expect(find.text('35%'), findsNothing);
    expect(find.text('90 votes'), findsOneWidget);
  });

  testWidgets('author can mark a post sold and reopen it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    final Finder textbook = find.widgetWithText(
      PostCard,
      'Selling my CS201 textbook',
    );
    expect(
      find.descendant(of: textbook, matching: find.byType(SolvedBadge)),
      findsNothing,
    );

    await postMenu(tester, 'Mark sold', card: textbook);
    expect(
      find.descendant(of: textbook, matching: find.text('Sold')),
      findsOneWidget,
    );

    await postMenu(tester, 'Reopen', card: textbook);
    expect(find.text('Sold'), findsNothing);
    await tapVisible(
      tester,
      find.descendant(of: textbook, matching: find.byTooltip('More options')),
    );
    expect(find.text('Mark sold'), findsOneWidget);
  });

  testWidgets('double tap upvotes a post and never takes it back', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await showAllCommunities(tester);

    final Finder card = find.widgetWithText(
      PostCard,
      'Anyone selling a used calculator?',
    );
    expect(find.descendant(of: card, matching: find.text('12')), findsOne);

    await doubleTap(tester, find.text('Anyone selling a used calculator?'));
    expect(find.descendant(of: card, matching: find.text('13')), findsOne);
    // Still on the Home Feed, the double tap did not open the post.
    expect(searchField, findsOneWidget);

    await doubleTap(tester, find.text('Anyone selling a used calculator?'));
    expect(find.descendant(of: card, matching: find.text('13')), findsOne);

    // A single tap still opens the post.
    await openPost(tester, 'Anyone selling a used calculator?');
    expect(find.textContaining('Comments ('), findsOneWidget);
  });

  testWidgets('tapping a username opens their profile', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    // calc_dealer posts in Marketplace, which the user has not joined.
    await showAllCommunities(tester);

    await tapName(tester, '@calc_dealer');
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(find.text('Karma'), findsOneWidget);
    expect(find.text('Anyone selling a used calculator?'), findsOneWidget);
    // Other people's saved posts are private.
    expect(profileTab('Saved'), findsNothing);

    await tapVisible(tester, profileTab('Comments'));
    expect(
      find.text('That would work, thank you! I will message you.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(UserProfileScreen), findsNothing);
  });

  testWidgets('alumni profiles show the badge', (WidgetTester tester) async {
    await pumpApp(tester);
    await logIn(tester);
    // From a comment of the alumni user under "CS310 Step 2 questions".
    await openPost(tester, 'CS310 Step 2 questions');
    await scrollTo(tester, find.textContaining('@coffee_addict'));
    await tapName(tester, '@coffee_addict');
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(
      find.byWidgetPredicate((Widget w) => w is AlumniBadge && w.large),
      findsOneWidget,
    );
  });

  testWidgets('own name opens the Profile tab, community name its page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await showAllCommunities(tester);

    await tapName(tester, 'su/Marketplace');
    expect(find.byType(CommunityScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openPost(tester, 'Anyone selling a used calculator?');
    await scrollTo(tester, find.textContaining('@night_owl (you)'));
    await tapName(tester, '@night_owl (you)');
    expect(find.byType(UserProfileScreen), findsNothing);
    expect(profileTab('Saved'), findsOneWidget);
    expect(find.text('@night_owl'), findsOneWidget);
  });

  testWidgets('Share opens the phone share menu, Copy link is in the menu', (
    WidgetTester tester,
  ) async {
    final List<String> shared = mockShareMenu(tester);
    final List<String> copied = mockClipboard(tester);
    await pumpApp(tester);
    await logIn(tester);

    final Finder card = find.widgetWithText(PostCard, 'Best CS310 resources?');
    final Finder share = find.descendant(
      of: card,
      matching: find.byTooltip('Share'),
    );
    await tester.ensureVisible(share);
    await tester.pumpAndSettle();
    await tester.tap(share);
    await tester.pumpAndSettle();
    // One tap goes straight to the phone's menu with the installed apps.
    expect(shared, <String>[
      '"Best CS310 resources?" in su/Courses on SUtory\n'
          'https://sutory.app/p/p_resources',
    ]);

    await postMenu(tester, 'Copy link', card: card);
    expect(copied, <String>['https://sutory.app/p/p_resources']);
    expect(find.text('Link copied'), findsOneWidget);
  });

  testWidgets('without a share menu the link is copied instead', (
    WidgetTester tester,
  ) async {
    // The phone refuses to open its share menu.
    const MethodChannel channel = MethodChannel(
      'dev.fluttercommunity.plus/share',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall call) async => throw PlatformException(code: 'unavailable'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final List<String> copied = mockClipboard(tester);
    await pumpApp(tester);
    await logIn(tester);

    final Finder share = find.descendant(
      of: find.widgetWithText(PostCard, 'Best CS310 resources?'),
      matching: find.byTooltip('Share'),
    );
    await tapVisible(tester, share);
    expect(copied, <String>['https://sutory.app/p/p_resources']);
    expect(find.textContaining('the link was copied'), findsOneWidget);
  });

  testWidgets('community pages share an invite link', (
    WidgetTester tester,
  ) async {
    final List<String> shared = mockShareMenu(tester);
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('su/Courses'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
    expect(shared.single, startsWith('Join su/Courses on SUtory'));
    expect(shared.single, endsWith('https://sutory.app/join/c_courses'));
  });

  testWidgets('pasting an invite link joins the community', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Join with a link'));
    await tester.pumpAndSettle();

    final Finder field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    final Finder join = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Join'),
    );
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.text('Paste the link first'), findsOneWidget);

    await tester.enterText(field, 'https://example.com/join/c_events');
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.text('This is not a SUtory invite link'), findsOneWidget);

    await tester.enterText(field, 'sutory.app/join/c_missing');
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.text('This community does not exist anymore'), findsOneWidget);

    await tester.enterText(field, 'https://sutory.app/join/c_events');
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CommunityScreen), findsOneWidget);
    expect(find.text('You joined su/Events'), findsOneWidget);
    expect(find.text('Joined'), findsOneWidget);
  });

  testWidgets('an invite to a joined community just opens it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Join with a link'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'sutory.app/join/c_courses',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(CommunityScreen), findsOneWidget);
    expect(find.text("You're already in su/Courses"), findsOneWidget);
    expect(find.text('Joined'), findsOneWidget);
  });

  testWidgets('private communities need a request to join', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('su/Chess Society'));
    expect(find.byType(PrivateBadge), findsWidgets);

    await tester.tap(find.text('su/Chess Society'));
    await tester.pumpAndSettle();
    expect(find.text('Private community'), findsOneWidget);
    expect(find.textContaining('This community is private'), findsOneWidget);

    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();
    expect(find.text('Requested'), findsOneWidget);
    expect(find.textContaining('Your request was sent'), findsOneWidget);

    // Tapping again takes the request back.
    await tester.tap(find.text('Requested'));
    await tester.pumpAndSettle();
    expect(find.text('Request'), findsOneWidget);
  });

  testWidgets('an invite to a private community sends a request', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Join with a link'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'sutory.app/join/c_chess',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(CommunityScreen), findsOneWidget);
    expect(find.text('Request sent to su/Chess Society'), findsOneWidget);
    expect(find.text('Requested'), findsOneWidget);
  });

  testWidgets('admins accept requests and manage members', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('su/Debate Society'));
    await tester.tap(find.text('su/Debate Society'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    expect(find.text('Join requests · 2'), findsOneWidget);
    expect(find.text('Members · 4'), findsOneWidget);

    await tester.tap(find.text('Accept').first);
    await tester.pumpAndSettle();
    expect(find.text('@calc_dealer is now a member'), findsOneWidget);
    await tester.tap(find.byTooltip('Decline'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Join requests'), findsNothing);
    expect(find.text('Members · 5'), findsOneWidget);

    // Make dormlord an admin.
    await tester.tap(find.byTooltip('Options for @dormlord'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make admin'));
    await tester.pumpAndSettle();
    expect(find.text('Admin'), findsNWidgets(2));

    // Remove lostinlib after confirming.
    await tapVisible(tester, find.byTooltip('Options for @lostinlib'));
    await tester.tap(find.text('Remove from community'));
    await tester.pumpAndSettle();
    expect(find.text('Remove @lostinlib?'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('@lostinlib'), findsNothing);
    expect(find.text('Members · 4'), findsOneWidget);
  });

  testWidgets('only admins see the Members button', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.groups_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('su/Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Members'), findsNothing);
  });

  testWidgets('saved posts show up on the profile', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await showAllCommunities(tester);

    final Finder concert = find.widgetWithText(
      PostCard,
      'Free concert tonight?',
    );
    await scrollTo(tester, concert);
    await tester.tap(
      find.descendant(of: concert, matching: find.byTooltip('Save')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved to your profile'), findsOneWidget);
    expect(
      find.descendant(of: concert, matching: find.byTooltip('Unsave')),
      findsOneWidget,
    );
    // Let the snack bar go away before using the bottom bar.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tapVisible(tester, profileTab('Saved'));
    expect(find.text('Free concert tonight?'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Unsave'));
    expect(find.text('Free concert tonight?'), findsNothing);
    expect(
      find.text('Tap the bookmark on a post to save it for later.'),
      findsOneWidget,
    );
  });

  testWidgets('the bell opens notifications that lead to the post', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(
      find.textContaining('@calc_dealer replied to your comment'),
      findsOne,
    );
    expect(
      find.text('That would work, thank you! I will message you.'),
      findsOne,
    );
    expect(find.textContaining('and 8 others upvoted your post'), findsOne);
    expect(find.text('This week'), findsOneWidget);

    await tester.tap(find.textContaining('replied to your comment'));
    await tester.pumpAndSettle();
    expect(find.byType(PostDetailScreen), findsOneWidget);
    expect(find.text('Anyone selling a used calculator?'), findsOneWidget);
  });

  testWidgets('an event notification opens the club on its events', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.textContaining('added an event'));
    expect(find.byType(CommunityScreen), findsOneWidget);
    expect(find.byType(EventCard), findsWidgets);
    expect(find.text('Line follower race'), findsOneWidget);
  });

  testWidgets('unread notifications show on the bell until read', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    Finder bellLabel(String text) =>
        find.descendant(of: find.byType(Badge), matching: find.text(text));
    expect(bellLabel('3'), findsOneWidget);

    // Opening one marks it read.
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('unread-dot')), findsNWidgets(3));
    await tester.tap(find.textContaining('replied to your comment'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('unread-dot')), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(bellLabel('2'), findsOneWidget);

    // Mark all as read empties the badge and turns the button off.
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('unread-dot')), findsNothing);
    final IconButton markAll = tester.widget(
      find.widgetWithIcon(IconButton, Icons.done_all_rounded),
    );
    expect(markAll.onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(Badge), matching: find.byType(Text)),
      findsNothing,
    );
  });

  testWidgets('notification types can be turned off in settings', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    Finder bellLabel(String text) =>
        find.descendant(of: find.byType(Badge), matching: find.text(text));
    expect(bellLabel('3'), findsOneWidget);

    // The gear on the Notifications page opens the notification settings.
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.textContaining('commented on your post'), findsWidgets);
    await tester.tap(find.byTooltip('Notification settings'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationSettingsScreen), findsOneWidget);

    // Turning comments off hides them and lowers the count on the bell.
    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('commented on your post'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(bellLabel('2'), findsOneWidget);

    // Settings -> Notifications shows the same switches, comments still off.
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    final SwitchListTile comments = tester.widget(
      find.widgetWithText(SwitchListTile, 'Comments'),
    );
    expect(comments.value, isFalse);
    final SwitchListTile replies = tester.widget(
      find.widgetWithText(SwitchListTile, 'Replies'),
    );
    expect(replies.value, isTrue);
  });

  test('notifications are grouped by day', () {
    final DateTime now = DateTime(2026, 12, 16, 12);
    String section(DateTime time) => NotificationsScreen.sectionOf(time, now);
    expect(section(DateTime(2026, 12, 16, 0, 5)), 'Today');
    expect(section(DateTime(2026, 12, 15, 23, 50)), 'This week');
    expect(section(DateTime(2026, 12, 10, 13)), 'This week');
    expect(section(DateTime(2026, 12, 9, 11)), 'Earlier');
  });

  testWidgets('delete asks for confirmation and removes the card', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    expect(find.text('Selling my CS201 textbook'), findsOneWidget);
    await postMenu(tester, 'Delete');
    expect(find.text('Delete post?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Selling my CS201 textbook'), findsNothing);
    expect(find.text('Post deleted'), findsOneWidget);
  });

  testWidgets('report needs a reason and then confirms', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);

    await postMenu(tester, 'Report');
    expect(find.text('Report post'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Report'));
    await tester.pumpAndSettle();
    expect(find.text('Please select a reason'), findsOneWidget);

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Report'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Report submitted'), findsOneWidget);
  });

  // Walks through every screen and dialog. A RenderFlex overflow is reported
  // as an exception, which makes the test fail.
  for (final Size size in const <Size>[
    Size(320, 568), // small phone
    Size(360, 640), // compact Android phone
    Size(430, 932), // large phone
  ]) {
    testWidgets('no overflow on a ${size.width.toInt()}x'
        '${size.height.toInt()} screen', (WidgetTester tester) async {
      await pumpApp(tester, size: size);

      // Sign Up and back.
      await tapVisible(tester, find.text("Don't have an account? Sign up"));
      await tapVisible(tester, find.text('Sign Up'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await logIn(tester);
      await showAllCommunities(tester);

      // Home Feed -> Post Detail -> Report dialog -> comments.
      await openPost(tester, 'Anyone selling a used calculator?');
      await postMenu(tester, 'Report');
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.textContaining('Comments ('));
      expect(find.textContaining('Comments ('), findsOneWidget);

      // Comment author -> their profile.
      await scrollTo(tester, find.textContaining('@calc_dealer').last);
      await tapName(tester, '@calc_dealer', last: true);
      await tapVisible(tester, profileTab('Comments'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Create Post form with validation errors.
      await openCreatePostForm(tester);
      await tapVisible(tester, find.text('Post'));
      await tapVisible(tester, find.text('Add image'));
      await tapVisible(tester, find.text('Add poll'));
      await tapVisible(tester, find.text('Add option'));
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Communities -> Join with a link dialog -> Community Page.
      await tester.tap(find.byIcon(Icons.groups_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Join with a link'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'https://example.com/a/very/long/link/that/is/not/an/invite',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Join'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('su/Courses'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(CommunityScreen),
          matching: find.text('Course questions and discussions'),
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Official club -> Events tab.
      await scrollTo(tester, find.text('su/Robotics Club'));
      await tester.tap(find.text('su/Robotics Club'));
      await tester.pumpAndSettle();
      await scrollTo(tester, clubTab('Events'));
      await tapVisible(tester, clubTab('Events'));
      await tapVisible(tester, find.text("I'm going").first);
      await tester.tap(find.byTooltip('New event'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Create event'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Private community -> Members with requests and the member menu.
      await scrollTo(tester, find.text('su/Debate Society'));
      await tester.tap(find.text('su/Debate Society'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Members'));
      await tester.tap(find.byTooltip('Options for @dormlord'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from community'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Search from the app bar.
      await tester.tap(searchField);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'cs310');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();

      // Notifications -> the post of a reply.
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.textContaining('replied to your comment'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mark all as read'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Profile -> Comments tab -> Delete dialog.
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tapVisible(tester, profileTab('Comments'));
      await tapVisible(tester, profileTab('Saved'));
      await tapVisible(tester, profileTab('Posts'));
      await postMenu(tester, 'Delete');
      expect(find.text('Delete post?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Settings in both themes.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
    });
  }

  group('communities from the database', () {
    Finder tileOf(String name) => find.widgetWithText(CommunityTile, name);
    Finder inTile(String name, Finder finder) =>
        find.descendant(of: tileOf(name), matching: finder);

    Future<void> openCommunities(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.groups_outlined));
      await tester.pumpAndSettle();
    }

    testWidgets('after login the communities come from the database', (
      WidgetTester tester,
    ) async {
      final FakeCommunityService service = FakeCommunityService();
      await pumpApp(tester, communityService: service);
      await logIn(tester);
      await openCommunities(tester);

      expect(service.docs.keys, contains('c_courses'));
      expect(find.text('su/Courses'), findsOneWidget);
    });

    testWidgets('Join is saved for the user and updates the member count', (
      WidgetTester tester,
    ) async {
      final FakeCommunityService service = FakeCommunityService();
      await pumpApp(tester, communityService: service);
      await logIn(tester);
      await openCommunities(tester);

      final String uid = fakeUid('student@sabanciuniv.edu');
      await tester.tap(inTile('su/Events', find.text('Join')));
      await tester.pumpAndSettle();

      expect(service.membersOf('c_events'), contains(uid));
      expect(inTile('su/Events', find.text('Joined')), findsOneWidget);
      expect(
        inTile('su/Events', find.textContaining('911 members')),
        findsOneWidget,
      );

      // Leave again.
      await tester.tap(inTile('su/Events', find.text('Joined')));
      await tester.pumpAndSettle();
      expect(service.membersOf('c_events'), isNot(contains(uid)));
      expect(
        inTile('su/Events', find.textContaining('910 members')),
        findsOneWidget,
      );
    });

    testWidgets('a failed Join is undone and explained', (
      WidgetTester tester,
    ) async {
      final FakeCommunityService service = FakeCommunityService();
      await pumpApp(tester, communityService: service);
      await logIn(tester);
      await openCommunities(tester);

      service.failNextWrite = 'No connection. Check your internet.';
      await tester.tap(inTile('su/Events', find.text('Join')));
      await tester.pumpAndSettle();

      expect(find.text('No connection. Check your internet.'), findsOneWidget);
      expect(inTile('su/Events', find.text('Join')), findsOneWidget);
      expect(
        service.membersOf('c_events'),
        isNot(contains(fakeUid('student@sabanciuniv.edu'))),
      );
    });

    testWidgets('a loading error shows Try again', (WidgetTester tester) async {
      final FakeCommunityService service = FakeCommunityService()
        ..failLoading = 'No connection. Check your internet.';
      await pumpApp(tester, communityService: service);
      await logIn(tester);
      await openCommunities(tester);

      expect(find.text('No connection. Check your internet.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      service.failLoading = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsNothing);
      expect(find.text('su/Courses'), findsOneWidget);
    });
  });

  group('photos in posts', () {
    Future<void> openCreatePost(WidgetTester tester) =>
        openCreatePostForm(tester);

    testWidgets('Add image attaches the photo chosen on the phone', (
      WidgetTester tester,
    ) async {
      final FakeImageService images = FakeImageService();
      await pumpApp(tester, imageService: images);
      await logIn(tester);
      await openCreatePost(tester);

      await tapVisible(tester, find.text('Add image'));
      expect(images.picks, 1);
      expect(find.text('Remove image'), findsOneWidget);
      expect(find.text('Add image'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (Widget widget) => widget is Image && widget.image is MemoryImage,
        ),
        findsOneWidget,
      );

      await tapVisible(tester, find.text('Remove image'));
      expect(find.text('Add image'), findsOneWidget);
    });

    testWidgets('closing the photo picker attaches nothing', (
      WidgetTester tester,
    ) async {
      final FakeImageService images = FakeImageService()..cancel = true;
      await pumpApp(tester, imageService: images);
      await logIn(tester);
      await openCreatePost(tester);

      await tapVisible(tester, find.text('Add image'));
      expect(images.picks, 1);
      expect(find.text('Remove image'), findsNothing);
      expect(find.text('Add image'), findsOneWidget);
    });

    testWidgets('a photo that cannot be used is explained', (
      WidgetTester tester,
    ) async {
      final FakeImageService images = FakeImageService()
        ..failWith = 'This photo is too large. Please choose a smaller one.';
      await pumpApp(tester, imageService: images);
      await logIn(tester);
      await openCreatePost(tester);

      await tapVisible(tester, find.text('Add image'));
      expect(
        find.text('This photo is too large. Please choose a smaller one.'),
        findsOneWidget,
      );
      expect(find.text('Remove image'), findsNothing);
    });
  });
}
