import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';

/// AppState together with a fake Firestore: after login, posts, comments
/// and votes are saved there, and posts from other phones show up.
void main() {
  final DateTime now = DateTime(2026, 12, 18, 12);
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

  /// Lets the stream listeners and the writes run.
  Future<void> settle() async {
    for (int i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Post otherPost(String id) => Post(
    id: id,
    communityId: 'c_courses',
    authorId: other.id,
    title: 'Posted from another phone',
    content: 'Hello from Firestore',
    createdAt: now,
  );

  setUp(() {
    service = FakePostService();
    state = AppState(
      initialData: SampleData.data(now),
      postService: service,
      loadUser: (String id) async => id == other.id ? other : null,
    );
  });

  tearDown(() => state.dispose());

  test('nothing is saved before the user logs in', () {
    expect(state.isConnected, isFalse);
    state.addPost(communityId: 'c_courses', title: 'Local', content: 'Only');
    expect(service.posts, isEmpty);
  });

  test('after login the profile is the current user and posts load', () async {
    await service.savePost(otherPost('fs_old'));
    state.connectUser(me);
    await settle();

    expect(state.isConnected, isTrue);
    expect(state.currentUser.username, 'melih');
    expect(state.postById('fs_old'), isNotNull);
    expect(state.userById(other.id).username, 'sezgin');
    // The sample posts are still there.
    expect(state.posts(), hasLength(14));
  });

  test('a new post is saved once, with the user as author', () async {
    state.connectUser(me);
    final Post post = state.addPost(
      communityId: 'c_courses',
      title: 'CS310 demo',
      content: 'Who is presenting?',
    );
    await settle();

    expect(service.posts[post.id]!['authorId'], 'uid_me');
    expect(service.posts[post.id]!['title'], 'CS310 demo');
    expect(state.posts().where((Post p) => p.id == post.id), hasLength(1));
    expect(state.myPosts.first.id, post.id);
    expect(state.isOwnPost(state.postById(post.id)!), isTrue);
  });

  test('edits and votes are saved', () async {
    state.connectUser(me);
    final Post post = state.addPost(
      communityId: 'c_courses',
      title: 'Old title',
      content: 'Text',
    );
    state.updatePost(
      post.id,
      communityId: 'c_courses',
      title: 'New title',
      content: 'Text',
    );
    state.votePost(post.id, 1);
    await settle();

    expect(service.posts[post.id]!['title'], 'New title');
    expect(service.posts[post.id]!['votes'], <String, dynamic>{'uid_me': 1});
    expect(state.postById(post.id)!.score, 1);

    state.votePost(post.id, 1);
    await settle();
    expect(service.posts[post.id]!['votes'], isEmpty);
    expect(state.postById(post.id)!.score, 0);
  });

  test('comments on Firestore posts are saved, sample posts stay', () async {
    state.connectUser(me);
    final Post post = state.addPost(
      communityId: 'c_courses',
      title: 'Question',
      content: 'Text',
    );
    state.addComment(postId: post.id, content: 'First!');
    state.addComment(postId: 'p_step2', content: 'Only on this phone');
    await settle();

    expect(service.comments, hasLength(1));
    final String commentId = service.comments.keys.single;
    expect(service.comments[commentId]!['authorId'], 'uid_me');
    expect(state.commentsForPost(post.id), hasLength(1));

    state.voteComment(commentId, -1);
    await settle();
    expect(service.comments[commentId]!['votes'], <String, dynamic>{
      'uid_me': -1,
    });

    state.deleteComment(commentId);
    await settle();
    expect(service.comments, isEmpty);
    expect(state.commentsForPost(post.id), isEmpty);
  });

  test('posts from other phones appear and disappear live', () async {
    state.connectUser(me);
    await settle();

    await service.savePost(otherPost('fs_live'));
    await settle();
    expect(state.postById('fs_live')!.title, 'Posted from another phone');
    expect(state.isOwnPost(state.postById('fs_live')!), isFalse);

    await service.deletePost('fs_live');
    await settle();
    expect(state.postById('fs_live'), isNull);
  });

  group('notifications', () {
    test('after login only the user\'s own notifications are shown', () async {
      expect(state.notifications, isNotEmpty);
      state.connectUser(me);
      await settle();
      expect(state.notifications, isEmpty);
      expect(state.unreadNotificationCount, 0);
    });

    test('a comment on someone else\'s post notifies its author', () async {
      await service.savePost(otherPost('fs_other'));
      state.connectUser(me);
      await settle();

      state.addComment(postId: 'fs_other', content: 'Nice question');
      await settle();

      expect(service.notifications, hasLength(1));
      final Map<String, dynamic> sent = service.notifications.values.single;
      expect(sent['recipientId'], other.id);
      expect(sent['actorId'], me.id);
      expect(sent['type'], 'comment');
      expect(sent['postId'], 'fs_other');
    });

    test('nothing is sent for the user\'s own posts', () async {
      state.connectUser(me);
      final Post post = state.addPost(
        communityId: 'c_courses',
        title: 'My own post',
        content: 'Text',
      );
      state.addComment(postId: post.id, content: 'Commenting myself');
      state.votePost(post.id, 1);
      await settle();
      expect(service.notifications, isEmpty);
    });

    test('an upvote notifies the author only once', () async {
      await service.savePost(otherPost('fs_other'));
      state.connectUser(me);
      await settle();

      state.votePost('fs_other', 1);
      state.votePost('fs_other', 1);
      state.votePost('fs_other', 1);
      state.votePost('fs_other', -1);
      await settle();

      expect(service.notifications.keys, <String>['upvote_fs_other_uid_me']);
      expect(service.notifications.values.single['type'], 'upvote');
    });

    test('notifications for the user arrive live and can be read', () async {
      await service.savePost(otherPost('fs_other'));
      state.connectUser(me);
      await settle();
      final int unreadBefore = state.unreadNotificationCount;

      await service.sendNotification(
        me.id,
        AppNotification(
          id: 'n_live',
          type: NotificationType.upvote,
          actorId: other.id,
          createdAt: now,
          postId: 'fs_other',
        ),
      );
      await settle();
      expect(
        state.notifications.map((AppNotification n) => n.id),
        contains('n_live'),
      );
      expect(state.unreadNotificationCount, unreadBefore + 1);

      state.markNotificationRead('n_live');
      await settle();
      expect(service.notifications['n_live']!['isRead'], isTrue);
      expect(state.unreadNotificationCount, unreadBefore);
    });
  });

  test('deleting a Firestore post deletes it there too', () async {
    state.connectUser(me);
    final Post post = state.addPost(
      communityId: 'c_courses',
      title: 'Delete me',
      content: 'Text',
    );
    state.addComment(postId: post.id, content: 'A comment');
    await settle();

    state.deletePost(post.id);
    await settle();
    expect(service.posts, isEmpty);
    expect(service.comments, isEmpty);
    expect(state.postById(post.id), isNull);
  });
}
