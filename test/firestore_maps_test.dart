import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/poll.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/models/post_tag.dart';

/// Posts and comments are saved to Firestore as maps. These tests check
/// that a post or comment comes back the same after toMap / fromMap, and
/// that votes are split into the current user's vote and everyone else's.
void main() {
  final DateTime created = DateTime(2026, 12, 17, 10, 30);

  group('post map', () {
    final Post post = Post(
      id: 'p1',
      communityId: 'c_courses',
      authorId: 'uid_melih',
      title: 'CS310 final questions',
      content: 'Which chapters are included?',
      createdAt: created,
      imageUrl: 'https://example.com/a.png',
      tag: PostTag.question,
      isSolved: true,
      isPinned: true,
      poll: Poll.create(<String>['Yes', 'No']),
    );

    test('a post comes back the same', () {
      final Post copy = Post.fromMap('p1', post.toMap());
      expect(copy.id, 'p1');
      expect(copy.communityId, 'c_courses');
      expect(copy.authorId, 'uid_melih');
      expect(copy.title, 'CS310 final questions');
      expect(copy.content, 'Which chapters are included?');
      expect(copy.createdAt, created);
      expect(copy.imageUrl, 'https://example.com/a.png');
      expect(copy.tag, PostTag.question);
      expect(copy.isSolved, isTrue);
      expect(copy.isPinned, isTrue);
      expect(copy.poll!.options, <String>['Yes', 'No']);
      expect(copy.poll!.totalVotes, 0);
    });

    test('the id and the votes are not stored inside the map', () {
      final Map<String, dynamic> map = post.copyWith(userVote: 1).toMap();
      expect(map.containsKey('id'), isFalse);
      expect(map.containsKey('votes'), isFalse);
      expect(map.containsKey('userVote'), isFalse);
    });

    test('votes are split into mine and everyone else', () {
      final Map<String, dynamic> map = post.toMap()
        ..['votes'] = <String, dynamic>{
          'uid_melih': 1,
          'a': 1,
          'b': 1,
          'c': -1,
        }
        ..['pollVotes'] = <String, dynamic>{'uid_melih': 1, 'a': 0, 'b': 1};

      final Post mine = Post.fromMap('p1', map, currentUserId: 'uid_melih');
      expect(mine.userVote, 1);
      expect(mine.votes, 1);
      expect(mine.score, 2);
      expect(mine.poll!.userChoice, 1);
      expect(mine.poll!.votesFor(0), 1);
      expect(mine.poll!.votesFor(1), 2);

      final Post someoneElse = Post.fromMap('p1', map, currentUserId: 'x');
      expect(someoneElse.userVote, 0);
      expect(someoneElse.score, 2);
      expect(someoneElse.poll!.hasVoted, isFalse);
      expect(someoneElse.poll!.totalVotes, 3);
    });

    test('missing or wrong fields get safe defaults', () {
      final Post empty = Post.fromMap('p2', <String, dynamic>{
        'title': 42,
        'tag': 'not a tag',
        'imageUrl': '',
        'votes': 'oops',
        'pollOptions': <String>['Only one'],
      });
      expect(empty.title, '');
      expect(empty.tag, isNull);
      expect(empty.hasImage, isFalse);
      expect(empty.score, 0);
      expect(empty.poll, isNull);
      expect(Post.fromMap('p3', null).content, '');
    });
  });

  group('comment map', () {
    final Comment reply = Comment(
      id: 'cm1',
      postId: 'p1',
      authorId: 'uid_melih',
      content: 'Chapters 1 to 6.',
      createdAt: created,
      parentId: 'cm0',
      editedAt: created.add(const Duration(minutes: 5)),
    );

    test('a comment comes back the same', () {
      final Comment copy = Comment.fromMap('cm1', reply.toMap());
      expect(copy.postId, 'p1');
      expect(copy.authorId, 'uid_melih');
      expect(copy.content, 'Chapters 1 to 6.');
      expect(copy.createdAt, created);
      expect(copy.parentId, 'cm0');
      expect(copy.isReply, isTrue);
      expect(copy.isEdited, isTrue);
      expect(copy.editedAt, created.add(const Duration(minutes: 5)));
    });

    test('a top-level comment that was never edited stays that way', () {
      final Comment top = Comment(
        id: 'cm0',
        postId: 'p1',
        authorId: 'a',
        content: 'When is the final?',
        createdAt: created,
      );
      final Comment copy = Comment.fromMap('cm0', top.toMap());
      expect(copy.isReply, isFalse);
      expect(copy.isEdited, isFalse);
    });

    test('comment votes are split into mine and everyone else', () {
      final Map<String, dynamic> map = reply.toMap()
        ..['votes'] = <String, dynamic>{'uid_melih': -1, 'a': 1, 'b': 1};
      final Comment copy = Comment.fromMap(
        'cm1',
        map,
        currentUserId: 'uid_melih',
      );
      expect(copy.userVote, -1);
      expect(copy.votes, 2);
      expect(copy.score, 1);
    });
  });
}
