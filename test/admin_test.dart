import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/app.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/state/app_state.dart';
import 'package:sutory/state/auth_controller.dart';
import 'package:sutory/utils/app_admin.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_community.dart';
import 'fakes/fake_image_service.dart';
import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';

/// The admin account (admin.fatih@sabanciuniv.edu), the Admin panel, bans and
/// deleting communities.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  final DateTime now = DateTime(2026, 12, 20, 12);
  final AppUser admin = AppUser(
    id: 'uid_admin',
    username: 'admin',
    email: AppAdmin.email,
    joinedAt: DateTime(2026, 12, 20),
  );
  final AppUser me = AppUser(
    id: 'uid_me',
    username: 'melih',
    email: 'melih@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 17),
  );
  final AppUser troll = AppUser(
    id: 'uid_troll',
    username: 'troll',
    email: 'troll@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 17),
  );

  Future<void> settle() async {
    for (int i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Post postBy(String id, String authorId, {String community = 'c_courses'}) =>
      Post(
        id: id,
        communityId: community,
        authorId: authorId,
        title: 'Rude post',
        content: 'Text',
        createdAt: now,
      );

  group('AppState', () {
    late FakePostService posts;
    late FakeUserService users;
    late FakeCommunityService communities;

    setUp(() {
      posts = FakePostService();
      users = FakeUserService(<AppUser>[admin, me, troll]);
      communities = FakeCommunityService();
    });

    AppState stateFor(AppUser user) {
      final AppState state = AppState(
        initialData: SampleData.data(now),
        postService: posts,
        userService: users,
        communityService: communities,
        loadUser: (String id) async => users.users[id],
      );
      addTearDown(state.dispose);
      state.connectUser(user);
      return state;
    }

    test(
      'the admin account is a moderator without config/moderators',
      () async {
        final AppState state = stateFor(admin);
        await settle();
        expect(state.isModerator, isTrue);
        expect(posts.moderators, isEmpty);

        final AppState student = stateFor(me);
        await settle();
        expect(student.isModerator, isFalse);
      },
    );

    test('a new report shows up for the admin right away', () async {
      final AppState state = stateFor(admin);
      await settle();
      expect(state.moderationQueue, isEmpty);

      await posts.savePost(postBy('fs_p1', troll.id));
      await posts.reportPost(
        postId: 'fs_p1',
        authorId: troll.id,
        reporterId: me.id,
        reason: 'harassment',
      );
      await settle();

      expect(state.moderationQueue.single.postId, 'fs_p1');
      expect(state.reportsAgainst(troll.id), 1);
    });

    test('Ban removes the reported post and bans its author', () async {
      await posts.savePost(postBy('fs_p1', troll.id));
      await posts.reportPost(
        postId: 'fs_p1',
        authorId: troll.id,
        reporterId: me.id,
        reason: 'spam',
      );
      final AppState state = stateFor(admin);
      await settle();

      state.banAuthor(state.moderationQueue.single);
      await settle();

      expect(users.bans, <String, String>{troll.id: admin.id});
      expect(state.isBanned(troll.id), isTrue);
      expect(posts.posts.containsKey('fs_p1'), isFalse);
      expect(posts.reports, isEmpty);
    });

    test("a banned user's posts are hidden from everyone else", () async {
      await posts.savePost(postBy('fs_p1', troll.id));
      final AppState student = stateFor(me);
      final AppState state = stateFor(admin);
      await settle();
      final Post post = student.postById('fs_p1')!;
      expect(student.canSeePost(post), isTrue);

      state.setBanned(troll.id, banned: true);
      await settle();
      expect(student.isBanned(troll.id), isTrue);
      expect(student.canSeePost(student.postById('fs_p1')!), isFalse);
      // The admin still sees them, to review.
      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);

      state.setBanned(troll.id, banned: false);
      await settle();
      expect(users.bans, isEmpty);
      expect(student.canSeePost(student.postById('fs_p1')!), isTrue);
    });

    test(
      'nobody can ban themselves or the admin, and students cannot ban',
      () async {
        final AppState state = stateFor(admin);
        final AppState student = stateFor(me);
        await settle();

        expect(state.canBan(admin.id), isFalse);
        expect(state.canBan(troll.id), isTrue);
        expect(student.canBan(troll.id), isFalse);
        student.setBanned(troll.id, banned: true);
        await settle();
        expect(users.bans, isEmpty);
      },
    );

    test('the Users list has every profile', () async {
      final AppState state = stateFor(admin);
      await settle();
      expect(state.allUsers.map((AppUser u) => u.username), <String>[
        'admin',
        'melih',
        'troll',
      ]);
    });

    test('the admin deletes a community with its posts', () async {
      final AppState state = stateFor(admin);
      await settle();
      await posts.savePost(postBy('fs_p1', troll.id, community: 'c_dorms'));
      await posts.savePost(postBy('fs_p2', troll.id));
      await settle();
      expect(state.communityById('c_dorms'), isNotNull);

      state.deleteCommunity('c_dorms');
      await settle();

      expect(communities.docs.containsKey('c_dorms'), isFalse);
      expect(state.communityById('c_dorms'), isNull);
      expect(posts.posts.containsKey('fs_p1'), isFalse);
      expect(posts.posts.containsKey('fs_p2'), isTrue);
    });

    test('students cannot delete communities', () async {
      final AppState student = stateFor(me);
      await settle();
      student.deleteCommunity('c_dorms');
      await settle();
      expect(communities.docs.containsKey('c_dorms'), isTrue);
    });
  });

  group('login', () {
    late FakeAuthService auth;
    late FakeUserService users;
    late AuthController controller;

    setUp(() {
      auth = FakeAuthService()..unverifiedEmails.add(AppAdmin.email);
      users = FakeUserService();
      controller = AuthController(authService: auth, userService: users);
    });

    tearDown(() => controller.dispose());

    test('the admin logs in without verifying the email', () async {
      await controller.signIn(email: AppAdmin.email, password: 'any-password');
      expect(controller.status, AuthStatus.signedIn);
      expect(controller.profile!.username, 'admin_fatih');
    });

    test('a banned user cannot log in', () async {
      users.bans[fakeUid('troll@sabanciuniv.edu')] = 'uid_admin';
      await controller.signIn(
        email: 'troll@sabanciuniv.edu',
        password: 'secret123',
      );
      expect(controller.status, AuthStatus.banned);
      expect(controller.profile, isNull);
    });

    test('other unverified emails still have to verify', () async {
      auth.unverifiedEmails.add('new@sabanciuniv.edu');
      await controller.signIn(
        email: 'new@sabanciuniv.edu',
        password: 'secret123',
      );
      expect(controller.status, AuthStatus.needsVerification);
    });
  });

  group('screens', () {
    Future<void> pumpAs(
      WidgetTester tester, {
      required String email,
      FakeUserService? users,
      FakePostService? posts,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        SutoryApp(
          initialData: SampleData.data(),
          authService: FakeAuthService()..unverifiedEmails.add(AppAdmin.email),
          userService: users ?? FakeUserService(),
          postService: posts ?? FakePostService(),
          communityService: FakeCommunityService(),
          imageService: FakeImageService(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), email);
      await tester.enterText(find.byType(TextFormField).at(1), 'any-password');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
    }

    testWidgets('the admin lands on the Admin panel with the reports', (
      WidgetTester tester,
    ) async {
      final FakePostService posts = FakePostService();
      await posts.savePost(postBy('fs_p1', 'uid_troll'));
      await posts.reportPost(
        postId: 'fs_p1',
        authorId: 'uid_troll',
        reporterId: 'uid_me',
        reason: 'spam',
      );
      await pumpAs(tester, email: AppAdmin.email, posts: posts);

      expect(find.text('Admin panel'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Rude post'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Ban'));
      await tester.pumpAndSettle();
      expect(find.textContaining('They can no longer log in'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Ban'));
      await tester.pumpAndSettle();

      expect(find.text('Rude post'), findsNothing);
      expect(find.text('No open reports. All clear!'), findsOneWidget);
      expect(posts.posts.containsKey('fs_p1'), isFalse);
    });

    testWidgets('the admin deletes a community from the panel', (
      WidgetTester tester,
    ) async {
      await pumpAs(tester, email: AppAdmin.email);
      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete community').first);
      await tester.pumpAndSettle();
      expect(find.textContaining("can't be undone"), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('was deleted.'), findsOneWidget);
    });

    testWidgets('students keep their normal Home', (WidgetTester tester) async {
      await pumpAs(tester, email: 'student@sabanciuniv.edu');
      expect(find.text('Admin panel'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a banned user only sees the ban and Log out', (
      WidgetTester tester,
    ) async {
      final FakeUserService users = FakeUserService();
      users.bans[fakeUid('troll@sabanciuniv.edu')] = 'uid_admin';
      await pumpAs(tester, email: 'troll@sabanciuniv.edu', users: users);

      expect(find.text('Your account is banned'), findsOneWidget);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Log In'), findsOneWidget);
    });

    testWidgets('a ban takes effect right away, and so does lifting it', (
      WidgetTester tester,
    ) async {
      final FakeUserService users = FakeUserService();
      final String troll = fakeUid('troll@sabanciuniv.edu');
      await pumpAs(tester, email: 'troll@sabanciuniv.edu', users: users);
      expect(find.text('Home'), findsOneWidget);

      // A moderator bans the user while they are in the app, even on a
      // screen opened on top of Home.
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await users.setBanned(troll, true, byUid: 'uid_admin');
      await tester.pumpAndSettle();
      expect(find.text('Your account is banned'), findsOneWidget);
      expect(find.text('Home'), findsNothing);

      // The ban is lifted: the app opens again.
      await users.setBanned(troll, false, byUid: 'uid_admin');
      await tester.pumpAndSettle();
      expect(find.text('Your account is banned'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
