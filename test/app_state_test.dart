import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/account_type.dart';
import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/club_event.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/models/poll.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/models/post_tag.dart';
import 'package:sutory/services/community_service.dart';
import 'package:sutory/state/app_state.dart';
import 'package:sutory/utils/formatters.dart';
import 'package:sutory/utils/validators.dart';

import 'fakes/sample_data.dart';

void main() {
  final DateTime now = DateTime(2026, 11, 12, 12);
  late AppState state;

  setUp(() => state = AppState(initialData: SampleData.data(now)));

  group('posts', () {
    test('sample posts are sorted newest first by default', () {
      final List<Post> posts = state.posts();
      expect(posts, hasLength(13));
      expect(posts.first.title, 'Anyone selling a used calculator?');
      for (int i = 1; i < posts.length; i++) {
        expect(posts[i - 1].createdAt.isBefore(posts[i].createdAt), isFalse);
      }
    });

    test('sorting by vote count puts the highest score first', () {
      final List<Post> posts = state.posts(sort: PostSort.voteCount);
      expect(posts.first.title, 'CS310 Step 2 questions');
      for (int i = 1; i < posts.length; i++) {
        expect(posts[i - 1].score, greaterThanOrEqualTo(posts[i].score));
      }
    });

    test('posts can be filtered by community', () {
      expect(state.posts(communityId: 'c_courses'), hasLength(3));
      expect(state.posts(communityId: 'c_events'), hasLength(1));
    });

    test('voting toggles and switches direction', () {
      state.votePost('p_step2', 1);
      expect(state.postById('p_step2')!.score, 25);
      state.votePost('p_step2', 1);
      expect(state.postById('p_step2')!.score, 24);
      state.votePost('p_step2', -1);
      expect(state.postById('p_step2')!.score, 23);
      state.votePost('p_step2', 1);
      expect(state.postById('p_step2')!.score, 25);
    });

    test('posts and comments can be listed per user', () {
      expect(state.postsBy('u_calc_dealer').map((Post p) => p.id), <String>[
        'p_calculator',
        'p_film_ideas',
      ]);
      expect(state.commentsBy('u_coffee_addict'), hasLength(2));
      expect(state.postsBy('u_nobody'), isEmpty);
      expect(state.myPosts, state.postsBy('u_night_owl'));
    });

    test('a new post belongs to the current user and is on top', () {
      final Post created = state.addPost(
        communityId: 'c_dorms',
        title: ' New title ',
        content: ' Body text here ',
      );
      expect(state.posts().first.id, created.id);
      expect(created.title, 'New title');
      expect(state.isOwnPost(created), isTrue);
      expect(state.myPosts, hasLength(3));
    });

    test('editing a post changes its fields and can remove the image', () {
      state.updatePost(
        'p_textbook',
        communityId: 'c_events',
        title: 'Edited',
        content: 'Edited body text',
      );
      final Post edited = state.postById('p_textbook')!;
      expect(edited.title, 'Edited');
      expect(edited.communityId, 'c_events');
      expect(edited.hasImage, isFalse);
    });

    test('deleting a post also removes its comments', () {
      final Post mine = state.addPost(
        communityId: 'c_courses',
        title: 'Mine',
        content: 'Text of my post',
      );
      state.addComment(postId: mine.id, content: 'A comment');
      expect(state.commentCount(mine.id), 1);

      state.deletePost(mine.id);
      expect(state.postById(mine.id), isNull);
      expect(state.commentCount(mine.id), 0);
      expect(state.posts(), hasLength(13));
    });

    test("other users' posts cannot be deleted", () {
      state.deletePost('p_step2');
      expect(state.postById('p_step2'), isNotNull);
    });
  });

  group('home feed', () {
    test('shows joined communities and the user\'s own posts', () {
      final List<Post> feed = state.homeFeed();
      expect(feed, hasLength(8));
      final List<String> titles = <String>[
        for (final Post post in feed) post.title,
      ];
      expect(titles, contains('Best CS310 resources?'));
      // Own post in Marketplace, which the user has not joined.
      expect(titles, contains('Selling my CS201 textbook'));
      expect(titles, isNot(contains('Anyone selling a used calculator?')));
      expect(titles, isNot(contains('Free concert tonight?')));
    });

    test('all communities shows every post', () {
      expect(state.homeFeed(scope: FeedScope.all), hasLength(13));
    });

    test('joining a community adds its posts to the feed', () {
      state.toggleJoin('c_marketplace');
      final List<Post> feed = state.homeFeed();
      expect(feed, hasLength(9));
      expect(
        feed.map((Post post) => post.title),
        contains('Anyone selling a used calculator?'),
      );
    });

    test('a new post lands on top even in a community not joined', () {
      final Post created = state.addPost(
        communityId: 'c_events',
        title: 'Board game night',
        content: 'Anyone up for board games on Friday evening?',
      );
      expect(state.homeFeed().first.id, created.id);
    });

    test('the feed keeps the tag filter', () {
      final List<Post> forSale = state.homeFeed(tag: PostTag.forSale);
      expect(forSale.single.title, 'Selling my CS201 textbook');
    });
  });

  group('tags', () {
    test('posts can be filtered by tag', () {
      final List<Post> forSale = state.posts(tag: PostTag.forSale);
      expect(forSale, hasLength(1));
      expect(forSale.single.title, 'Selling my CS201 textbook');
      expect(state.posts(tag: PostTag.question), hasLength(4));
      expect(
        state.posts(communityId: 'c_courses', tag: PostTag.discussion),
        hasLength(1),
      );
    });

    test('a new post keeps its tag', () {
      final Post created = state.addPost(
        communityId: 'c_lost_found',
        title: 'Found a student card',
        content: 'Found a student card near the library entrance.',
        tag: PostTag.lostFound,
      );
      expect(created.tag, PostTag.lostFound);
      expect(created.isSolved, isFalse);
    });

    test('marking solved toggles and only works for solvable tags', () {
      state.toggleSolved('p_textbook');
      expect(state.postById('p_textbook')!.showsSolved, isTrue);
      state.toggleSolved('p_textbook');
      expect(state.postById('p_textbook')!.isSolved, isFalse);

      // A discussion cannot be solved.
      state.toggleSolved('p_laundry');
      expect(state.postById('p_laundry')!.isSolved, isFalse);
    });

    test('changing the tag clears the solved mark', () {
      state.toggleSolved('p_textbook');
      state.updatePost(
        'p_textbook',
        communityId: 'c_marketplace',
        title: 'Selling my CS201 textbook',
        content: 'Barely used and no highlighting.',
        tag: PostTag.discussion,
      );
      final Post edited = state.postById('p_textbook')!;
      expect(edited.tag, PostTag.discussion);
      expect(edited.isSolved, isFalse);
    });

    test('editing without a tag removes it', () {
      state.updatePost(
        'p_laundry',
        communityId: 'c_dorms',
        title: 'Dorm laundry broken again',
        content: 'Two of the three washing machines are broken.',
      );
      expect(state.postById('p_laundry')!.tag, isNull);
    });
  });

  group('polls', () {
    test('results count the user vote and add up to one', () {
      const Poll poll = Poll(options: <String>['A', 'B'], votes: <int>[3, 1]);
      expect(poll.totalVotes, 4);
      expect(poll.shareOf(0), 0.75);

      final Poll voted = poll.choose(1);
      expect(voted.totalVotes, 5);
      expect(voted.votesFor(1), 2);
      expect(voted.shareOf(0) + voted.shareOf(1), closeTo(1, 0.0001));
    });

    test('a new poll has no votes', () {
      final Poll poll = Poll.create(<String>[' Yes ', 'No']);
      expect(poll.options, <String>['Yes', 'No']);
      expect(poll.totalVotes, 0);
      expect(poll.shareOf(0), 0);
    });

    test('voting picks, moves and takes back the vote', () {
      state.votePoll('p_quiet_hours', 2);
      expect(state.postById('p_quiet_hours')!.poll!.userChoice, 2);

      state.votePoll('p_quiet_hours', 0);
      final Poll moved = state.postById('p_quiet_hours')!.poll!;
      expect(moved.userChoice, 0);
      expect(moved.totalVotes, 91);

      state.votePoll('p_quiet_hours', 0);
      expect(state.postById('p_quiet_hours')!.poll!.hasVoted, isFalse);
    });

    test('a new post can have a poll', () {
      final Post created = state.addPost(
        communityId: 'c_events',
        title: 'Movie night?',
        content: 'Which day works best for a movie night?',
        poll: Poll.create(<String>['Friday', 'Saturday']),
      );
      expect(created.poll!.options, <String>['Friday', 'Saturday']);
    });
  });

  group('accounts', () {
    test('the email domain decides student or alumni', () {
      expect(AccountType.fromEmail('ali@sabanciuniv.edu'), AccountType.student);
      expect(
        AccountType.fromEmail(' Ali@Alumni.SabanciUniv.edu '),
        AccountType.alumni,
      );
    });

    test('other addresses are not university accounts', () {
      for (final String email in <String>[
        'ali@gmail.com',
        '@sabanciuniv.edu',
        'ali@fakesabanciuniv.edu',
        'ali@sabanciuniv.edu.tr',
        'a@b@sabanciuniv.edu',
        'ali veli@sabanciuniv.edu',
        'ali',
      ]) {
        expect(AccountType.fromEmail(email), isNull, reason: email);
      }
    });

    test('signing in with an alumni email makes the user alumni', () {
      expect(state.currentUser.isAlumni, isFalse);
      state.signIn(email: 'night.owl@alumni.sabanciuniv.edu');
      expect(state.currentUser.isAlumni, isTrue);
      expect(state.currentUser.username, 'night_owl');
      state.signIn(email: 'night.owl@sabanciuniv.edu');
      expect(state.currentUser.accountType, AccountType.student);
    });
  });

  group('events', () {
    test('club events are listed soonest first', () {
      final List<ClubEvent> events = state.events('c_robotics');
      expect(events.map((ClubEvent e) => e.id), <String>[
        'e_arduino',
        'e_race',
      ]);
      expect(events.first.startsAt.isAfter(now), isTrue);
      expect(state.events('c_courses'), isEmpty);
    });

    test("I'm going toggles and changes the count", () {
      expect(state.events('c_robotics').first.going, 23);
      state.toggleGoing('e_arduino');
      expect(state.events('c_robotics').first.isGoing, isTrue);
      expect(state.events('c_robotics').first.going, 24);
      state.toggleGoing('e_arduino');
      expect(state.events('c_robotics').first.going, 23);
    });
  });

  group('new events', () {
    test('admins can add events, others cannot', () {
      final DateTime later = now.add(const Duration(days: 1));
      final ClubEvent? added = state.addEvent(
        communityId: 'c_robotics',
        title: '  Soldering basics ',
        place: 'FENS G032',
        startsAt: later,
      );
      expect(added, isNotNull);
      expect(state.events('c_robotics').first.title, 'Soldering basics');
      expect(state.events('c_robotics'), hasLength(3));

      expect(
        state.addEvent(
          communityId: 'c_film',
          title: 'Not my club',
          place: 'FASS',
          startsAt: later,
        ),
        isNull,
      );
      expect(state.events('c_film'), hasLength(2));
    });

    test('event form rules', () {
      expect(Validators.eventTitle(''), 'Title is required');
      expect(Validators.eventTitle('ab'), isNotNull);
      expect(Validators.eventTitle('Robot race'), isNull);
      expect(Validators.eventPlace('  '), 'Place is required');
      expect(Validators.eventPlace('FENS L062'), isNull);
      expect(Validators.eventTime(null), 'Pick a date and time');
      expect(
        Validators.eventTime(now.subtract(const Duration(hours: 1)), now: now),
        'The event must be in the future',
      );
      expect(
        Validators.eventTime(now.add(const Duration(hours: 1)), now: now),
        isNull,
      );
    });
  });

  group('saved posts', () {
    test('nothing is saved at the start', () {
      expect(state.savedPosts, isEmpty);
      expect(state.isSaved('p_concert'), isFalse);
    });

    test('saving toggles and the last saved post comes first', () {
      state.toggleSaved('p_concert');
      state.toggleSaved('p_umbrella');
      expect(state.isSaved('p_concert'), isTrue);
      expect(state.savedPosts.map((Post p) => p.id), <String>[
        'p_umbrella',
        'p_concert',
      ]);

      state.toggleSaved('p_concert');
      expect(state.isSaved('p_concert'), isFalse);
      expect(state.savedPosts.map((Post p) => p.id), <String>['p_umbrella']);
    });

    test('a deleted post is no longer saved', () {
      state.toggleSaved('p_textbook');
      state.deletePost('p_textbook');
      expect(state.isSaved('p_textbook'), isFalse);
      expect(state.savedPosts, isEmpty);
    });
  });

  group('notifications', () {
    test('newest first, three of them unread', () {
      final List<AppNotification> all = state.notifications;
      expect(all, hasLength(6));
      expect(all.first.type, NotificationType.reply);
      expect(all.first.commentId, 'cm_5');
      expect(all.last.type, NotificationType.pinned);
      expect(state.unreadNotificationCount, 3);
    });

    test('opening one marks only that one read', () {
      state.markNotificationRead('n_reply_calculator');
      expect(state.unreadNotificationCount, 2);
      expect(state.notifications.first.isRead, isTrue);

      // Opening it again or an unknown id changes nothing.
      state.markNotificationRead('n_reply_calculator');
      state.markNotificationRead('n_missing');
      expect(state.unreadNotificationCount, 2);
    });

    test('mark all as read clears the count', () {
      state.markAllNotificationsRead();
      expect(state.unreadNotificationCount, 0);
      expect(state.notifications, hasLength(6));
    });

    test('notifications of a deleted post are hidden', () {
      state.deletePost('p_laundry');
      expect(state.notifications, hasLength(4));
      expect(state.unreadNotificationCount, 2);
    });

    test('deleting a comment hides the reply notification under it', () {
      // cm_5 is calc_dealer's reply to the user's comment cm_4.
      state.deleteComment('cm_4');
      expect(
        state.notifications.map((AppNotification n) => n.id),
        isNot(contains('n_reply_calculator')),
      );
    });

    test('every notification type is on by default', () {
      for (final NotificationType type in NotificationType.values) {
        expect(state.isNotificationTypeEnabled(type), isTrue);
      }
    });

    test('turning a type off hides it and lowers the unread count', () {
      // Both comment notifications are on the laundry post, one unread.
      state.setNotificationTypeEnabled(NotificationType.comment, false);
      expect(
        state.isNotificationTypeEnabled(NotificationType.comment),
        isFalse,
      );
      expect(state.notifications, hasLength(4));
      expect(
        state.notifications.map((AppNotification n) => n.type),
        isNot(contains(NotificationType.comment)),
      );
      expect(state.unreadNotificationCount, 2);
    });

    test('turning a type back on shows its notifications again', () {
      state.setNotificationTypeEnabled(NotificationType.upvote, false);
      expect(state.notifications, hasLength(5));
      state.setNotificationTypeEnabled(NotificationType.upvote, true);
      expect(state.notifications, hasLength(6));
      expect(state.unreadNotificationCount, 3);
    });

    test('several types can be turned off at once', () {
      state.setNotificationTypeEnabled(NotificationType.event, false);
      state.setNotificationTypeEnabled(NotificationType.pinned, false);
      expect(state.notifications, hasLength(4));
      // Both were already read, so the bell count stays the same.
      expect(state.unreadNotificationCount, 3);
    });

    test('lookups used to build the notification text', () {
      expect(state.commentById('cm_5')?.authorId, 'u_calc_dealer');
      expect(state.eventById('e_race')?.title, 'Line follower race');
      expect(state.commentById('cm_missing'), isNull);
      expect(state.eventById('e_missing'), isNull);
    });
  });

  group('comments', () {
    test('replies are listed right after their parent comment', () {
      final List<Comment> thread = state.commentsForPost('p_step2');
      expect(thread.map((Comment c) => c.id), <String>['cm_1', 'cm_2', 'cm_3']);
      expect(thread[1].isReply, isTrue);
    });

    test('a reply to a reply stays one level deep', () {
      final Comment reply = state.commentsForPost('p_step2')[1];
      state.addComment(postId: 'p_step2', content: 'Nested', replyTo: reply);
      final List<Comment> thread = state.commentsForPost('p_step2');
      expect(thread[2].content, 'Nested');
      expect(thread[2].parentId, 'cm_1');
    });

    test('a new top-level comment is added at the end', () {
      state.addComment(postId: 'p_step2', content: '  Hello  ');
      expect(state.commentsForPost('p_step2').last.content, 'Hello');
      expect(state.commentCount('p_step2'), 4);
    });

    test('editing an own comment changes its text and marks it edited', () {
      state.editComment('cm_4', '  Updated text  ');
      final Comment edited = state
          .commentsForPost('p_calculator')
          .firstWhere((Comment c) => c.id == 'cm_4');
      expect(edited.content, 'Updated text');
      expect(edited.isEdited, isTrue);
    });

    test("other users' comments and empty text cannot be edited", () {
      state.editComment('cm_1', 'Hacked');
      state.editComment('cm_4', '   ');
      final List<Comment> all = <Comment>[
        ...state.commentsForPost('p_step2'),
        ...state.commentsForPost('p_calculator'),
      ];
      expect(all.firstWhere((Comment c) => c.id == 'cm_1').isEdited, isFalse);
      expect(all.firstWhere((Comment c) => c.id == 'cm_4').isEdited, isFalse);
    });

    test('deleting an own comment also removes its replies', () {
      expect(state.commentCount('p_calculator'), 2);
      state.deleteComment('cm_4');
      expect(state.commentCount('p_calculator'), 0);
    });

    test("other users' comments cannot be deleted", () {
      state.deleteComment('cm_1');
      expect(state.commentCount('p_step2'), 3);
    });
  });

  group('communities and search', () {
    test('join toggles the flag and the member count', () {
      state.toggleJoin('c_events');
      expect(state.communityById('c_events')!.isJoined, isTrue);
      expect(state.communityById('c_events')!.memberCount, 911);
      state.toggleJoin('c_events');
      expect(state.communityById('c_events')!.isJoined, isFalse);
      expect(state.communityById('c_events')!.memberCount, 910);
    });

    test('official clubs have admins and keep them when joined', () {
      expect(state.communityById('c_robotics')!.isOfficial, isTrue);
      expect(state.communityById('c_courses')!.isOfficial, isFalse);
      expect(state.isAdminOf('c_robotics'), isTrue);
      expect(state.isAdminOf('c_film'), isFalse);
      expect(state.isAdminOf('c_courses'), isFalse);

      state.toggleJoin('c_film');
      expect(state.communityById('c_film')!.isOfficial, isTrue);
      expect(state.communityById('c_film')!.isAdmin('u_tea_enjoyer'), isTrue);
    });

    test('pinned posts come first on the community page only', () {
      final List<Post> robotics = state.posts(
        communityId: 'c_robotics',
        sort: PostSort.newest,
      );
      expect(robotics.first.id, 'p_robotics_welcome');
      expect(robotics.first.isPinned, isTrue);
      // The pinned post is older, so on Home it is not on top.
      expect(state.posts().first.isPinned, isFalse);
    });

    test('only admins can pin and unpin', () {
      state.togglePinned('p_robotics_board');
      expect(state.postById('p_robotics_board')!.isPinned, isTrue);
      state.togglePinned('p_robotics_welcome');
      expect(state.postById('p_robotics_welcome')!.isPinned, isFalse);

      // Film Club is run by someone else.
      state.togglePinned('p_film_ideas');
      expect(state.postById('p_film_ideas')!.isPinned, isFalse);
      // Normal communities have no admins.
      state.togglePinned('p_concert');
      expect(state.postById('p_concert')!.isPinned, isFalse);
    });

    test('moving a pinned post to another community unpins it', () {
      state.updatePost(
        'p_robotics_welcome',
        communityId: 'c_events',
        title: 'Welcome! Read this before the first meeting',
        content: 'We meet every Wednesday at 18:30 in FENS L062.',
      );
      expect(state.postById('p_robotics_welcome')!.isPinned, isFalse);
    });

    test('search matches title, community and author', () {
      expect(state.searchPosts('calculator'), hasLength(1));
      expect(state.searchPosts('MARKETPLACE'), hasLength(2));
      expect(state.searchPosts('coffee_addict'), hasLength(1));
      expect(state.searchPosts('zzzz'), isEmpty);
      expect(state.searchCommunities('lost').single.name, 'Lost & Found');
    });

    test('an empty query returns everything', () {
      expect(state.searchPosts(''), hasLength(13));
      expect(state.searchCommunities('  '), hasLength(9));
    });
  });

  group('private communities', () {
    List<String> names(List<AppUser> users) => <String>[
      for (final AppUser user in users) user.username,
    ];

    test('joining sends a request that can be taken back', () {
      expect(state.communityById('c_chess')!.canSeePosts, isFalse);
      state.toggleJoin('c_chess');
      Community chess = state.communityById('c_chess')!;
      expect(chess.isRequested, isTrue);
      expect(chess.isJoined, isFalse);
      expect(chess.memberCount, 2);

      state.toggleJoin('c_chess');
      chess = state.communityById('c_chess')!;
      expect(chess.isRequested, isFalse);
    });

    test('the only admin cannot leave', () async {
      final String? error = await state.toggleJoin('c_debate');
      expect(error, contains('only admin'));
      expect(state.communityById('c_debate')!.isJoined, isTrue);
    });

    test('an admin who leaves gives up the role', () async {
      state.setAdmin('c_debate', 'u_dormlord', admin: true);
      expect(await state.toggleJoin('c_debate'), isNull);
      final Community debate = state.communityById('c_debate')!;
      expect(debate.isJoined, isFalse);
      expect(debate.isRequested, isFalse);
      expect(debate.canSeePosts, isFalse);
      expect(debate.adminIds, <String>['u_dormlord']);
      expect(state.isAdminOf('c_debate'), isFalse);
    });

    test('posts can only be written in joined communities', () {
      final List<String> ids = <String>[
        for (final Community c in state.postableCommunities) c.id,
      ];
      expect(ids, contains('c_debate'));
      expect(ids, isNot(contains('c_chess')));
      expect(ids, isNot(contains('c_marketplace')));
      expect(state.canPostIn('c_courses'), isTrue);
      expect(state.canPostIn('c_marketplace'), isFalse);

      state.toggleJoin('c_marketplace');
      expect(state.canPostIn('c_marketplace'), isTrue);
    });

    test('posts of a private community are hidden from non-members', () {
      final Post secret = state.addPost(
        communityId: 'c_debate',
        title: 'Members only',
        content: 'Practice topics for Friday',
      );
      expect(state.homeFeed(scope: FeedScope.all), contains(secret));

      // Hand the admin role over and leave: the post disappears everywhere.
      state.setAdmin('c_debate', 'u_dormlord', admin: true);
      state.toggleJoin('c_debate');
      expect(state.canSeePost(secret), isFalse);
      expect(state.homeFeed(scope: FeedScope.all), isNot(contains(secret)));
      expect(state.searchPosts('Members only'), isEmpty);
      expect(state.posts(communityId: 'c_debate'), isEmpty);
      // The author still finds it on their own profile.
      expect(state.myPosts, contains(secret));
    });

    test('admins see join requests and can accept or decline them', () {
      expect(names(state.joinRequests('c_debate')), <String>[
        'calc_dealer',
        'tea_enjoyer',
      ]);
      state.answerJoinRequest('c_debate', 'u_calc_dealer', accept: true);
      state.answerJoinRequest('c_debate', 'u_tea_enjoyer', accept: false);

      expect(state.joinRequests('c_debate'), isEmpty);
      expect(names(state.members('c_debate')), contains('calc_dealer'));
      expect(names(state.members('c_debate')), isNot(contains('tea_enjoyer')));
      expect(state.communityById('c_debate')!.memberCount, 5);
    });

    test('non-admins see no requests and cannot answer them', () {
      state.toggleJoin('c_chess');
      expect(state.joinRequests('c_chess'), isEmpty);
      state.answerJoinRequest('c_robotics', 'u_lostinlib', accept: true);
      expect(state.communityById('c_robotics')!.memberIds, isEmpty);
    });

    test('members are listed admins first', () {
      expect(names(state.members('c_debate')), <String>[
        'night_owl',
        'dormlord',
        'lostinlib',
        'coffee_addict',
      ]);
      expect(names(state.members('c_chess')), <String>[
        'midterm_ghost',
        'lostinlib',
      ]);
    });

    test('admins can give and take the admin role', () {
      state.setAdmin('c_debate', 'u_dormlord', admin: true);
      expect(state.communityById('c_debate')!.isAdmin('u_dormlord'), isTrue);
      expect(names(state.members('c_debate')).take(2), <String>[
        'night_owl',
        'dormlord',
      ]);

      state.setAdmin('c_debate', 'u_dormlord', admin: false);
      expect(state.communityById('c_debate')!.isAdmin('u_dormlord'), isFalse);
    });

    test('the last admin keeps the role and strangers cannot be admins', () {
      state.setAdmin('c_debate', 'night_owl', admin: false);
      state.setAdmin('c_debate', 'u_night_owl', admin: false);
      expect(state.isAdminOf('c_debate'), isTrue);

      state.setAdmin('c_debate', 'u_midterm_ghost', admin: true);
      expect(
        state.communityById('c_debate')!.isAdmin('u_midterm_ghost'),
        isFalse,
      );
    });

    test('admins can remove members but not other admins', () {
      state.removeMember('c_debate', 'u_lostinlib');
      expect(names(state.members('c_debate')), isNot(contains('lostinlib')));
      expect(state.communityById('c_debate')!.memberCount, 3);

      state.setAdmin('c_debate', 'u_dormlord', admin: true);
      state.removeMember('c_debate', 'u_dormlord');
      expect(names(state.members('c_debate')), contains('dormlord'));
    });

    test('only admins can manage members', () {
      state.removeMember('c_chess', 'u_lostinlib');
      state.setAdmin('c_chess', 'u_lostinlib', admin: true);
      final Community chess = state.communityById('c_chess')!;
      expect(chess.memberIds, contains('u_lostinlib'));
      expect(chess.isAdmin('u_lostinlib'), isFalse);
    });
  });

  group('validators', () {
    test('poll options must be filled and different', () {
      expect(Validators.pollOption('Friday', <String>['Saturday']), isNull);
      expect(Validators.pollOption('  ', <String>[]), 'Option cannot be empty');
      expect(
        Validators.pollOption('Friday ', <String>['friday']),
        'Options must be different',
      );
      expect(
        Validators.pollOption('x' * 61, <String>[]),
        'Option must be at most 60 characters',
      );
    });

    test('university email must be a student or alumni address', () {
      expect(Validators.universityEmail('ali@sabanciuniv.edu'), isNull);
      expect(Validators.universityEmail(' Ali@SabanciUniv.edu '), isNull);
      expect(Validators.universityEmail('ali@alumni.sabanciuniv.edu'), isNull);
      expect(
        Validators.universityEmail('ali@gmail.com'),
        'Use your Sabancı University email',
      );
      expect(Validators.universityEmail('@sabanciuniv.edu'), isNotNull);
      expect(Validators.universityEmail(''), 'University email is required');
    });

    test('password rules', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
      expect(Validators.confirmPassword('a', 'b'), 'Passwords do not match');
      expect(Validators.confirmPassword('abc', 'abc'), isNull);
    });

    test('post title and content rules', () {
      expect(Validators.postTitle(''), 'Title is required');
      expect(Validators.postTitle('Hello world'), isNull);
      expect(Validators.postContent('short'), isNotNull);
      expect(Validators.postContent('long enough text'), isNull);
    });
  });

  group('formatters', () {
    test('compact counts', () {
      expect(Formatters.compactCount(640), '640');
      expect(Formatters.compactCount(1200), '1.2k');
      expect(Formatters.compactCount(1000), '1k');
    });

    test('relative time', () {
      DateTime ago(Duration d) => now.subtract(d);
      expect(
        Formatters.timeAgo(ago(const Duration(minutes: 40)), now: now),
        '40m',
      );
      expect(Formatters.timeAgo(ago(const Duration(hours: 3)), now: now), '3h');
      expect(Formatters.timeAgo(ago(const Duration(days: 2)), now: now), '2d');
    });

    test('event dates', () {
      final DateTime date = DateTime(2026, 12, 16, 18, 30);
      expect(Formatters.monthShort(date), 'DEC');
      expect(Formatters.weekdayTime(date), 'Wed 18:30');
      expect(Formatters.weekdayTime(DateTime(2026, 12, 20, 9, 5)), 'Sun 09:05');
    });
  });

  group('new communities', () {
    test('the creator is the first member and admin', () async {
      final Community created = await state.createCommunity(
        name: ' Photography ',
        description: 'Share your campus photos',
        isPrivate: true,
      );
      expect(created.displayName, 'su/Photography');
      expect(state.communityById(created.id), isNotNull);
      expect(created.isJoined, isTrue);
      expect(created.isPrivate, isTrue);
      expect(created.memberCount, 1);
      expect(state.isAdminOf(created.id), isTrue);
      expect(state.canPostIn(created.id), isTrue);
    });

    test('a name that is taken is refused', () async {
      expect(state.isCommunityNameTaken('courses'), isTrue);
      await expectLater(
        state.createCommunity(name: 'Courses', description: 'Again here'),
        throwsA(isA<CommunityException>()),
      );
      expect(state.communities, hasLength(9));
    });
  });

  group('trending', () {
    test('only posts of the last week with votes or comments count', () {
      final List<Post> hot = state.trendingPosts(now: now, limit: 50);
      expect(hot, isNotEmpty);
      for (final Post post in hot) {
        expect(state.engagement(post), greaterThan(0));
        expect(now.difference(post.createdAt).inDays, lessThan(7));
      }
      for (int i = 1; i < hot.length; i++) {
        expect(
          state.engagement(hot[i - 1]),
          greaterThanOrEqualTo(state.engagement(hot[i])),
        );
      }
      expect(state.trendingPosts(now: now, limit: 2), hasLength(2));
      // A week later nothing is new any more.
      final DateTime later = now.add(const Duration(days: 30));
      expect(state.trendingPosts(now: later), isEmpty);
    });

    test('a fresh busy post is hotter than an old one with the same votes', () {
      final Post post = state.posts().first;
      final double fresh = state.hotness(post, now: post.createdAt);
      final double old = state.hotness(
        post,
        now: post.createdAt.add(const Duration(days: 2)),
      );
      expect(fresh, greaterThan(old));
    });

    test('the Hot sort keeps every post', () {
      expect(state.posts(sort: PostSort.hot), hasLength(13));
    });
  });
}
