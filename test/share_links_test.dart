import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/utils/share_links.dart';

void main() {
  const Community courses = Community(
    id: 'c_courses',
    name: 'Courses',
    description: 'Course questions and discussions',
    memberCount: 1200,
  );
  final Post post = Post(
    id: 'p_resources',
    communityId: 'c_courses',
    authorId: 'u_lostinlib',
    title: 'Best CS310 resources?',
    content: 'Which resources helped you the most?',
    createdAt: DateTime(2026, 12, 18),
  );

  group('links', () {
    test('post and invite links', () {
      expect(
        ShareLinks.post('p_resources'),
        'https://sutory.app/p/p_resources',
      );
      expect(
        ShareLinks.invite('c_courses'),
        'https://sutory.app/join/c_courses',
      );
    });

    test('share messages end with the link', () {
      expect(
        ShareLinks.postMessage(post, courses),
        '"Best CS310 resources?" in su/Courses on SUtory\n'
        'https://sutory.app/p/p_resources',
      );
      expect(
        ShareLinks.inviteMessage(courses),
        'Join su/Courses on SUtory\nhttps://sutory.app/join/c_courses',
      );
    });
  });

  group('reading invite links', () {
    test('accepts the usual ways a link is pasted', () {
      for (final String text in <String>[
        'https://sutory.app/join/c_courses',
        '  https://sutory.app/join/c_courses  ',
        'sutory.app/join/c_courses',
        'http://www.sutory.app/join/c_courses/',
        'https://SUtory.app/join/c_courses',
      ]) {
        expect(
          ShareLinks.communityIdFromInvite(text),
          'c_courses',
          reason: text,
        );
      }
    });

    test('rejects anything else', () {
      for (final String text in <String>[
        '',
        'c_courses',
        'https://sutory.app/p/p_resources',
        'https://sutory.app/join',
        'https://sutory.app/join/c_courses/extra',
        'https://example.com/join/c_courses',
        'ftp://sutory.app/join/c_courses',
        'https://sutory.app/join/c courses',
      ]) {
        expect(ShareLinks.communityIdFromInvite(text), isNull, reason: text);
      }
    });
  });
}
