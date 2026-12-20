import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/models/report_record.dart';
import 'package:sutory/state/app_state.dart';
import 'package:sutory/utils/validators.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';

/// Reported posts and comments are hidden, and community admins remove or
/// keep them. Also the length limits that firestore.rules has too.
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
  late FakeUserService users;
  late AppState state;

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
        title: 'A post',
        content: 'Text',
        createdAt: now,
      );

  Future<void> reportThreeTimes(String postId) async {
    for (final String reporter in <String>['uid_a', 'uid_b', 'uid_c']) {
      await service.reportPost(
        postId: postId,
        authorId: other.id,
        reporterId: reporter,
        reason: 'spam',
      );
    }
  }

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

  group('reported posts', () {
    test('are hidden for the user who reported them', () async {
      await service.savePost(postBy('fs_p1', other.id));
      state.connectUser(me);
      await settle();
      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);

      state.reportPost('fs_p1', reason: 'spam');
      await settle();

      final Post post = state.postById('fs_p1')!;
      expect(post.reportedByMe, isTrue);
      expect(state.canSeePost(post), isFalse);
      expect(service.posts['fs_p1']!['reports'], <String, dynamic>{
        'uid_me': 'spam',
      });
    });

    test('are hidden for everyone after three reports', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(me);
      await settle();

      final Post post = state.postById('fs_p1')!;
      expect(post.reportCount, Post.hideAfterReports);
      expect(post.isHiddenByReports, isTrue);
      expect(state.canSeePost(post), isFalse);
    });

    test('one or two reports do not hide a post', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await service.reportPost(
        postId: 'fs_p1',
        authorId: other.id,
        reporterId: 'uid_a',
        reason: 'spam',
      );
      state.connectUser(me);
      await settle();
      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);
    });

    test('the author still sees their reported post', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(other);
      await settle();
      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);
    });
  });

  group('Hide post', () {
    test('hides a post only for the user, without a report', () async {
      await service.savePost(postBy('fs_p1', other.id));
      state.connectUser(me);
      await settle();

      state.setPostHidden('fs_p1', hidden: true);
      await settle();

      expect(state.canSeePost(state.postById('fs_p1')!), isFalse);
      expect(users.hidden['uid_me'], <String>['fs_p1']);
      expect(service.reports, isEmpty);
      expect(service.posts['fs_p1']!.containsKey('reports'), isFalse);
    });

    test('Undo shows the post again', () async {
      await service.savePost(postBy('fs_p1', other.id));
      state.connectUser(me);
      await settle();

      state.setPostHidden('fs_p1', hidden: true);
      state.setPostHidden('fs_p1', hidden: false);
      await settle();

      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);
      expect(users.hidden['uid_me'], isEmpty);
    });

    test('stays hidden after logging in again', () async {
      await service.savePost(postBy('fs_p1', other.id));
      users.hidden['uid_me'] = <String>['fs_p1'];
      state.connectUser(me);
      await settle();

      expect(state.canSeePost(state.postById('fs_p1')!), isFalse);
    });

    test('own posts cannot be hidden', () async {
      await service.savePost(postBy('fs_p1', me.id));
      state.connectUser(me);
      await settle();

      state.setPostHidden('fs_p1', hidden: true);
      expect(state.isPostHidden('fs_p1'), isFalse);
    });
  });

  group('community admins', () {
    late Community community;

    Future<void> setUpCommunity() async {
      state.connectUser(me);
      await settle();
      community = await state.createCommunity(
        name: 'Robotics',
        description: 'Robots',
      );
      await service.savePost(
        postBy('fs_p1', other.id, community: community.id),
      );
      await reportThreeTimes('fs_p1');
      await settle();
    }

    test('see hidden posts and the list of reports', () async {
      await setUpCommunity();
      final Post post = state.postById('fs_p1')!;

      expect(state.canModerate(post), isTrue);
      expect(state.canSeePost(post), isTrue);
      expect(
        state.reportedContentIn(community.id).posts.map((Post p) => p.id),
        <String>['fs_p1'],
      );
    });

    test('keep a reported post: its reports are cleared', () async {
      await setUpCommunity();

      state.keepReportedPost('fs_p1');
      await settle();

      expect(service.posts['fs_p1']!.containsKey('reports'), isFalse);
      expect(state.postById('fs_p1')!.reportCount, 0);
      expect(state.reportedContentIn(community.id).posts, isEmpty);
    });

    test('remove a reported post', () async {
      await setUpCommunity();

      state.deletePost('fs_p1');
      await settle();

      expect(state.postById('fs_p1'), isNull);
      expect(service.posts.containsKey('fs_p1'), isFalse);
    });

    test('of another community cannot remove a post', () async {
      await service.savePost(postBy('fs_p1', other.id));
      state.connectUser(me);
      await settle();

      final Post post = state.postById('fs_p1')!;
      expect(state.canModerate(post), isFalse);
      state.deletePost('fs_p1');
      await settle();
      expect(service.posts.containsKey('fs_p1'), isTrue);
    });
  });

  group('app moderators', () {
    test('normal users are not moderators', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(me);
      await settle();

      expect(state.isModerator, isFalse);
      expect(state.moderationQueue, isEmpty);
      state.moderatorRemove(
        ReportedItem(<ReportRecord>[
          ReportRecord.fromMap('fs_p1_uid_a', service.reports['fs_p1_uid_a']!),
        ]),
      );
      await settle();
      expect(service.posts.containsKey('fs_p1'), isTrue);
    });

    test('see the posts of private communities they did not join', () async {
      await service.savePost(postBy('fs_p1', other.id, community: 'c_chess'));
      state.connectUser(me);
      await settle();
      expect(state.canSeePost(state.postById('fs_p1')!), isFalse);

      final AppState moderatorState = AppState(
        initialData: SampleData.data(now),
        postService: service..moderators.add(me.id),
        userService: users,
        loadUser: (String id) async => id == other.id ? other : null,
      );
      addTearDown(moderatorState.dispose);
      moderatorState.connectUser(me);
      await settle();
      expect(moderatorState.isModerator, isTrue);
      expect(moderatorState.canSeePost(moderatorState.postById('fs_p1')!), isTrue);
    });

    test('see every report, also after a community admin kept it', () async {
      service.moderators.add(me.id);
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(me);
      await settle();

      expect(state.moderationQueue.single.count, 3);
      expect(state.moderationQueue.single.reasons, <String>['spam']);
      expect(state.canSeePost(state.postById('fs_p1')!), isTrue);

      // The admin of the community keeps the post.
      await service.clearPostReports('fs_p1');
      await settle();
      expect(state.moderationQueue.single.postId, 'fs_p1');
    });

    test('remove a reported post in any community', () async {
      service.moderators.add(me.id);
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(me);
      await settle();

      expect(state.canModerate(state.postById('fs_p1')!), isTrue);
      state.moderatorRemove(state.moderationQueue.single);
      await settle();

      expect(service.posts.containsKey('fs_p1'), isFalse);
      expect(service.reports, isEmpty);
      expect(state.moderationQueue, isEmpty);
    });

    test('dismiss the reports: the post is shown again', () async {
      service.moderators.add(me.id);
      await service.savePost(postBy('fs_p1', other.id));
      await reportThreeTimes('fs_p1');
      state.connectUser(me);
      await settle();

      state.dismissReports(state.moderationQueue.single);
      await settle();

      expect(service.posts.containsKey('fs_p1'), isTrue);
      expect(service.posts['fs_p1']!.containsKey('reports'), isFalse);
      expect(service.reports, isEmpty);
      expect(state.moderationQueue, isEmpty);
    });
  });

  group('reported comments', () {
    test('are hidden for the reporter and saved', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await service.saveComment(
        Comment(
          id: 'fs_c1',
          postId: 'fs_p1',
          authorId: other.id,
          content: 'Something mean',
          createdAt: now,
        ),
      );
      state.connectUser(me);
      await settle();
      expect(state.commentsForPost('fs_p1'), hasLength(1));

      state.reportComment('fs_c1', reason: 'harassment');
      await settle();

      expect(state.commentsForPost('fs_p1'), isEmpty);
      final Map<String, dynamic>? report = service.reports['fs_c1_uid_me'];
      expect(report, isNotNull);
      expect(report!['commentId'], 'fs_c1');
      expect(report['reason'], 'harassment');
    });

    test('users cannot report their own comments', () async {
      await service.savePost(postBy('fs_p1', other.id));
      await service.saveComment(
        Comment(
          id: 'fs_c1',
          postId: 'fs_p1',
          authorId: me.id,
          content: 'Mine',
          createdAt: now,
        ),
      );
      state.connectUser(me);
      await settle();

      state.reportComment('fs_c1', reason: 'spam');
      await settle();
      expect(service.reports, isEmpty);
    });
  });

  group('swearing is allowed', () {
    test('in posts, polls and comments', () {
      expect(Validators.postTitle('What the fuck is this exam'), isNull);
      expect(Validators.postContent('Bu hoca amk, final çok zordu'), isNull);
      expect(Validators.pollOption('siktir et', <String>['Yes']), isNull);
      expect(Validators.comment('This is shit'), isNull);
    });
  });

  group('length limits (same as firestore.rules)', () {
    test('post text', () {
      expect(Validators.postContent('a' * Validators.maxPostContent), isNull);
      expect(
        Validators.postContent('a' * (Validators.maxPostContent + 1)),
        isNotNull,
      );
    });

    test('comments', () {
      expect(Validators.comment('a' * Validators.maxComment), isNull);
      expect(Validators.comment('a' * (Validators.maxComment + 1)), isNotNull);
    });
  });
}
