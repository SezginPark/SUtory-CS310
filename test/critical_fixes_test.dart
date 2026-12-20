import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_post_service.dart';
import 'widget_test.dart' show pumpApp;

/// Reports that are saved, karma from votes and "Forgot password?".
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

  setUp(() {
    service = FakePostService();
    state = AppState(
      now: now,
      postService: service,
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
}
