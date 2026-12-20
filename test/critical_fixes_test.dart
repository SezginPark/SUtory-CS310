import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/screens/user_profile_screen.dart';
import 'package:sutory/screens/verify_email_screen.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';
import 'widget_test.dart'
    show logIn, pumpApp, showAllCommunities, tapName, tapVisible;

/// Reports that are saved, karma from votes, "Forgot password?" and
/// blocking users.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  final DateTime now = DateTime(2026, 12, 20, 12);
  final AppUser me = AppUser(
    id: 'uid_me',
    username: 'melih',
    email: 'melih@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 17),
  );
  final AppUser other = AppUser(
    id: 'uid_other',
    username: 'sezgin',
    email: 'sezgin@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 17),
  );

  late FakePostService service;
  late AppState state;

  Future<void> settle() async {
    for (int i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Post postBy(String id, String authorId) => Post(
    id: id,
    communityId: 'c_courses',
    authorId: authorId,
    title: 'A post',
    content: 'Text',
    createdAt: now,
  );

  late FakeUserService users;

  setUp(() {
    service = FakePostService();
    users = FakeUserService(<AppUser>[me, other]);
    state = AppState(
      initialData: SampleData.data(now),
      postService: service,
      userService: users,
      loadUser: (String id) async => id == other.id ? other : null,
    );
  });

  tearDown(() => state.dispose());

  group('reports', () {
    test('a report is saved for the moderators', () async {
      await service.savePost(postBy('fs_p1', other.id));
      state.connectUser(me);
      await settle();

      state.reportPost('fs_p1', reason: 'spam', details: '');
      await settle();

      final Map<String, dynamic>? report = service.reports['fs_p1_uid_me'];
      expect(report, isNotNull);
      expect(report!['reporterId'], 'uid_me');
      expect(report['authorId'], 'uid_other');
      expect(report['reason'], 'spam');
      expect(state.reportedPostIds, contains('fs_p1'));
    });

    test('users cannot report their own posts', () async {
      state.connectUser(me);
      final Post mine = state.addPost(
        communityId: 'c_courses',
        title: 'Mine',
        content: 'Text',
      );
      await settle();

      state.reportPost(mine.id, reason: 'spam');
      await settle();
      expect(service.reports, isEmpty);
    });
  });

  group('karma', () {
    test('comes from the votes on the user\'s posts and comments', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await service.savePost(postBy('fs_p2', other.id));
      await service.votePost('fs_p1', 'uid_a', 1);
      await service.votePost('fs_p1', 'uid_b', 1);
      await service.votePost('fs_p2', 'uid_a', -1);
      await service.saveComment(
        Comment(
          id: 'fs_c1',
          postId: 'fs_p1',
          authorId: other.id,
          content: 'Nice',
          createdAt: now,
        ),
      );
      await service.voteComment('fs_c1', 'uid_a', 1);
      state.connectUser(me);
      await settle();

      // +2 and -1 on the posts, +1 on the comment.
      expect(state.karmaOf(other.id), 2);

      // My upvote counts too.
      state.votePost('fs_p2', 1);
      await settle();
      expect(state.karmaOf(other.id), 3);
    });

    test('a new user starts with no karma', () async {
      state.connectUser(me);
      await settle();
      expect(state.karmaOf(me.id), 0);
    });
  });

  group('forgot password', () {
    testWidgets('sends a reset link to the email in the login form', (
      WidgetTester tester,
    ) async {
      final FakeAuthService auth = FakeAuthService();
      await pumpApp(tester, authService: auth);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'student@sabanciuniv.edu',
      );
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Reset your password'), findsOneWidget);

      await tester.tap(find.text('Send link'));
      await tester.pumpAndSettle();

      expect(auth.passwordResetsSent, <String>['student@sabanciuniv.edu']);
      expect(find.text('Reset your password'), findsNothing);
      expect(find.textContaining('reset your password'), findsOneWidget);
    });

    testWidgets('asks for a university email', (WidgetTester tester) async {
      final FakeAuthService auth = FakeAuthService();
      await pumpApp(tester, authService: auth);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('reset-email')),
        'someone@gmail.com',
      );
      await tester.tap(find.text('Send link'));
      await tester.pumpAndSettle();

      expect(auth.passwordResetsSent, isEmpty);
      expect(find.text('Reset your password'), findsOneWidget);
    });
  });

  group('blocking', () {
    test('hides the blocked user\'s posts, comments and notifications', () async {
      await service.savePost(postBy('fs_p1', other.id));
      final Post mine = postBy('fs_mine', me.id);
      await service.savePost(mine);
      await service.saveComment(
        Comment(
          id: 'fs_c1',
          postId: 'fs_mine',
          authorId: other.id,
          content: 'Hi',
          createdAt: now,
        ),
      );
      await service.sendNotification(
        me.id,
        AppNotification(
          id: 'n1',
          type: NotificationType.comment,
          actorId: other.id,
          createdAt: now,
          postId: 'fs_mine',
          commentId: 'fs_c1',
        ),
      );
      state.connectUser(me);
      await settle();
      expect(state.postById('fs_p1'), isNotNull);
      expect(state.posts().map((Post p) => p.id), contains('fs_p1'));
      expect(state.commentsForPost('fs_mine'), hasLength(1));
      expect(state.notifications, hasLength(1));

      state.setBlocked(other.id, blocked: true);
      await settle();
      expect(state.isBlocked(other.id), isTrue);
      expect(users.blocked[me.id], <String>[other.id]);
      expect(state.posts().map((Post p) => p.id), isNot(contains('fs_p1')));
      expect(state.postsBy(other.id), isEmpty);
      expect(state.commentsForPost('fs_mine'), isEmpty);
      expect(state.commentCount('fs_mine'), 0);
      expect(state.notifications, isEmpty);
      expect(state.blockedUsers.map((AppUser u) => u.id), <String>[other.id]);

      state.setBlocked(other.id, blocked: false);
      await settle();
      expect(users.blocked[me.id], isEmpty);
      expect(state.posts().map((Post p) => p.id), contains('fs_p1'));
      expect(state.commentsForPost('fs_mine'), hasLength(1));
    });

    test('the block list is loaded at login', () async {
      users.blocked[me.id] = <String>[other.id];
      state.connectUser(me);
      await settle();
      expect(state.isBlocked(other.id), isTrue);
    });

    test('users cannot block themselves', () async {
      state.connectUser(me);
      await settle();
      state.setBlocked(me.id, blocked: true);
      expect(state.isBlocked(me.id), isFalse);
    });

    testWidgets('block from a profile and unblock in Settings', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await logIn(tester);
      await showAllCommunities(tester);
      await tapName(tester, '@calc_dealer');
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block @calc_dealer'));
      await tester.pumpAndSettle();
      expect(find.text('Block @calc_dealer?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Block'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('blocked-notice')), findsOne);
      expect(find.text('Message'), findsNothing);
      expect(find.text('Anyone selling a used calculator?'), findsNothing);

      // Unblock from Settings -> Blocked users.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Anyone selling a used calculator?'), findsNothing);
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Blocked users'));
      expect(find.text('@calc_dealer'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Unblock'));
      await tester.pumpAndSettle();
      expect(find.text('@calc_dealer'), findsNothing);
      expect(find.textContaining('You have not blocked anyone'), findsOne);
    });
  });

  group('email verification', () {
    testWidgets('the app notices the verification by itself', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text("Don't have an account? Sign up"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'fresh_user');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'fresh.user@sabanciuniv.edu',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '123456');
      await tester.enterText(find.byType(TextFormField).at(3), '123456');
      await tapVisible(tester, find.text('Sign Up'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.text('Waiting for verification...'), findsOneWidget);

      // The user opens the link; a few seconds later the app moves on
      // without a tap.
      await tester.pump(VerifyEmailScreen.checkEvery);
      await tester.pumpAndSettle();
      expect(find.byType(VerifyEmailScreen), findsNothing);
      expect(find.text('Email verified. Welcome to SUtory!'), findsOneWidget);
    });
  });
}
