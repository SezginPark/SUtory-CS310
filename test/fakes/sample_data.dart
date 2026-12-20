import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/club_event.dart';
import 'package:sutory/models/comment.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/models/poll.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/models/post_tag.dart';
import 'package:sutory/state/initial_data.dart';

/// Made-up users, communities, posts and so on for the tests. The app
/// itself starts empty and loads everything from Firestore; these tests
/// run without Firebase, so they get this data instead (see
/// [InitialData]).
class SampleData {
  SampleData._();

  /// Everything below, as the data [AppState] starts with.
  static InitialData data([DateTime? now]) {
    final DateTime start = now ?? DateTime.now();
    return InitialData(
      currentUserId: currentUserId,
      users: users(),
      communities: communities(),
      posts: posts(start),
      comments: comments(start),
      events: events(start),
      notifications: notifications(start),
    );
  }

  /// Id of the user who is "logged in" in the tests.
  static const String currentUserId = 'u_night_owl';

  static List<AppUser> users() {
    return <AppUser>[
      AppUser(
        id: currentUserId,
        username: 'night_owl',
        email: 'night.owl@sabanciuniv.edu',
        joinedAt: DateTime(2026, 10, 5),
        karma: 128,
      ),
      AppUser(
        id: 'u_calc_dealer',
        username: 'calc_dealer',
        email: 'calc.dealer@sabanciuniv.edu',
        joinedAt: DateTime(2026, 9, 21),
        karma: 54,
      ),
      AppUser(
        id: 'u_midterm_ghost',
        username: 'midterm_ghost',
        email: 'midterm.ghost@sabanciuniv.edu',
        joinedAt: DateTime(2026, 9, 18),
        karma: 311,
      ),
      AppUser(
        id: 'u_lostinlib',
        username: 'lostinlib',
        email: 'lostinlib@sabanciuniv.edu',
        joinedAt: DateTime(2026, 9, 30),
        karma: 87,
      ),
      AppUser(
        id: 'u_coffee_addict',
        username: 'coffee_addict',
        email: 'coffee.addict@alumni.sabanciuniv.edu',
        joinedAt: DateTime(2026, 10, 2),
        karma: 203,
      ),
      AppUser(
        id: 'u_dormlord',
        username: 'dormlord',
        email: 'dormlord@sabanciuniv.edu',
        joinedAt: DateTime(2026, 10, 11),
        karma: 42,
      ),
      AppUser(
        id: 'u_tea_enjoyer',
        username: 'tea_enjoyer',
        email: 'tea.enjoyer@sabanciuniv.edu',
        joinedAt: DateTime(2026, 10, 14),
        karma: 96,
      ),
    ];
  }

  static List<Community> communities() {
    return const <Community>[
      Community(
        id: 'c_courses',
        name: 'Courses',
        description: 'Course questions and discussions',
        memberCount: 1200,
        isJoined: true,
      ),
      Community(
        id: 'c_dorms',
        name: 'Dorms',
        description: 'Dorm life, roommates and maintenance',
        memberCount: 640,
        isJoined: true,
      ),
      Community(
        id: 'c_events',
        name: 'Events',
        description: 'Concerts, club events and campus announcements',
        memberCount: 910,
      ),
      Community(
        id: 'c_lost_found',
        name: 'Lost & Found',
        description: 'Lost something on campus? Found something? Post it here',
        memberCount: 430,
      ),
      Community(
        id: 'c_marketplace',
        name: 'Marketplace',
        description: 'Buy and sell second-hand items with other students',
        memberCount: 780,
      ),
      Community(
        id: 'c_robotics',
        name: 'Robotics Club',
        description: 'Build robots, join competitions and learn together',
        memberCount: 260,
        isJoined: true,
        isOfficial: true,
        adminIds: <String>[currentUserId, 'u_dormlord'],
      ),
      Community(
        id: 'c_film',
        name: 'Film Club',
        description: 'Weekly screenings and film talks on campus',
        memberCount: 340,
        isOfficial: true,
        adminIds: <String>['u_tea_enjoyer'],
      ),
      Community(
        id: 'c_debate',
        name: 'Debate Society',
        description: 'Weekly debates and tournament practice, members only',
        memberCount: 4,
        isJoined: true,
        isPrivate: true,
        adminIds: <String>[currentUserId],
        memberIds: <String>['u_dormlord', 'u_lostinlib', 'u_coffee_addict'],
        requestIds: <String>['u_calc_dealer', 'u_tea_enjoyer'],
      ),
      Community(
        id: 'c_chess',
        name: 'Chess Society',
        description: 'Casual games and the campus championship, members only',
        memberCount: 2,
        isPrivate: true,
        adminIds: <String>['u_midterm_ghost'],
        memberIds: <String>['u_midterm_ghost', 'u_lostinlib'],
      ),
    ];
  }

  static List<Post> posts(DateTime now) {
    DateTime ago({int hours = 0, int minutes = 0}) {
      return now.subtract(Duration(hours: hours, minutes: minutes));
    }

    return <Post>[
      Post(
        id: 'p_calculator',
        communityId: 'c_marketplace',
        authorId: 'u_calc_dealer',
        title: 'Anyone selling a used calculator?',
        content:
            'I need a scientific calculator for the MATH201 final. '
            'A Casio fx-991 or something similar would be perfect. '
            'I can pick it up anywhere on campus.',
        createdAt: ago(hours: 1),
        votes: 12,
        tag: PostTag.question,
      ),
      Post(
        id: 'p_concert',
        communityId: 'c_events',
        authorId: 'u_tea_enjoyer',
        title: 'Free concert tonight?',
        content:
            'I heard there is a free concert at the amphitheatre tonight '
            'at 20:00. Does anyone know who is playing and whether we '
            'need to register first?',
        createdAt: ago(hours: 1, minutes: 20),
        votes: 12,
        tag: PostTag.event,
      ),
      Post(
        id: 'p_resources',
        communityId: 'c_courses',
        authorId: 'u_lostinlib',
        title: 'Best CS310 resources?',
        content:
            'Which resources helped you the most with Flutter layouts and '
            'navigation? Lecture slides are fine, but I am looking for '
            'extra practice material.',
        createdAt: ago(hours: 2),
        votes: 12,
        tag: PostTag.question,
        isSolved: true,
      ),
      Post(
        id: 'p_step2',
        communityId: 'c_courses',
        authorId: 'u_midterm_ghost',
        title: 'CS310 Step 2 questions',
        content:
            'Our group is working on the UI implementation step. Do we '
            'really need a custom font and both local and network images? '
            'Sharing my desk setup for motivation.',
        createdAt: ago(hours: 3),
        imageUrl: 'https://picsum.photos/seed/sutory-cs310/800/450',
        votes: 24,
        tag: PostTag.question,
      ),
      Post(
        id: 'p_textbook',
        communityId: 'c_marketplace',
        authorId: currentUserId,
        title: 'Selling my CS201 textbook',
        content:
            'Barely used and no highlighting. Half the bookstore price. '
            'I am usually around FENS in the afternoons.',
        createdAt: ago(hours: 4),
        imageUrl: 'https://picsum.photos/seed/sutory-books/800/450',
        votes: 9,
        tag: PostTag.forSale,
      ),
      Post(
        id: 'p_laundry',
        communityId: 'c_dorms',
        authorId: currentUserId,
        title: 'Dorm laundry broken again',
        content:
            'Two of the three washing machines in B8 are out of order '
            'again. Has anyone already reported it to the dorm office?',
        createdAt: ago(hours: 5),
        votes: 7,
        tag: PostTag.discussion,
      ),
      Post(
        id: 'p_midterm_tips',
        communityId: 'c_courses',
        authorId: 'u_coffee_addict',
        title: 'MATH201 midterm tips',
        content:
            'Solve the last three years of past exams and focus on the '
            'eigenvalue questions. The recitation problems are very close '
            'to what shows up in the exam.',
        createdAt: ago(hours: 6),
        votes: 15,
        tag: PostTag.discussion,
      ),
      Post(
        id: 'p_quiet_hours',
        communityId: 'c_dorms',
        authorId: 'u_tea_enjoyer',
        title: 'Should quiet hours start at 23:00 during finals?',
        content:
            'The dorm office asked for feedback. Vote so we can send '
            'them a clear answer before the finals start.',
        createdAt: ago(hours: 7),
        votes: 18,
        tag: PostTag.discussion,
        poll: const Poll(
          options: <String>[
            'Yes, 23:00 is fine',
            'No, keep it at 00:00',
            'Only during finals weeks',
          ],
          votes: <int>[42, 17, 31],
        ),
      ),
      Post(
        id: 'p_robotics_welcome',
        communityId: 'c_robotics',
        authorId: 'u_dormlord',
        title: 'Welcome! Read this before the first meeting',
        content:
            'We meet every Wednesday at 18:30 in FENS L062. New members '
            'are welcome and no experience is needed. Workshops are listed '
            'in the Events tab.',
        createdAt: ago(hours: 30),
        votes: 21,
        isPinned: true,
      ),
      Post(
        id: 'p_robotics_board',
        communityId: 'c_robotics',
        authorId: 'u_lostinlib',
        title: 'Which board should a beginner buy?',
        content:
            'I want to build a small line follower. Is an Arduino Uno '
            'enough or should I get an ESP32 right away?',
        createdAt: ago(hours: 20),
        votes: 6,
        tag: PostTag.question,
      ),
      Post(
        id: 'p_film_schedule',
        communityId: 'c_film',
        authorId: 'u_tea_enjoyer',
        title: 'December screening schedule',
        content:
            'Screenings are on Thursdays at 20:00 in the University '
            'Center cinema hall. Entry is free for members.',
        createdAt: ago(hours: 28),
        votes: 17,
        isPinned: true,
      ),
      Post(
        id: 'p_film_ideas',
        communityId: 'c_film',
        authorId: 'u_calc_dealer',
        title: 'Ideas for the next movie night?',
        content:
            'Something with subtitles that is not longer than two '
            'hours. Drop your ideas below.',
        createdAt: ago(hours: 22),
        votes: 4,
        tag: PostTag.discussion,
      ),
      Post(
        id: 'p_umbrella',
        communityId: 'c_lost_found',
        authorId: 'u_dormlord',
        title: 'Lost: black umbrella near FASS',
        content:
            'I left a black umbrella with a wooden handle in front of '
            'FASS G022 yesterday evening. Please message me if you saw it.',
        createdAt: ago(hours: 9),
        votes: 3,
        tag: PostTag.lostFound,
      ),
    ];
  }

  static List<Comment> comments(DateTime now) {
    DateTime ago({int hours = 0, int minutes = 0}) {
      return now.subtract(Duration(hours: hours, minutes: minutes));
    }

    return <Comment>[
      // CS310 Step 2 questions
      Comment(
        id: 'cm_1',
        postId: 'p_step2',
        authorId: 'u_lostinlib',
        content:
            'Yes, both are in the guideline. A logo works for the local '
            'image and any post photo for the network one.',
        createdAt: ago(hours: 2),
        votes: 5,
      ),
      Comment(
        id: 'cm_2',
        postId: 'p_step2',
        authorId: 'u_coffee_addict',
        content: 'Also do not forget the remove action on the card list.',
        createdAt: ago(hours: 1),
        parentId: 'cm_1',
        votes: 2,
      ),
      Comment(
        id: 'cm_3',
        postId: 'p_step2',
        authorId: 'u_dormlord',
        content: 'Thanks for asking, our group had the same question.',
        createdAt: ago(minutes: 40),
        votes: 1,
      ),
      // Anyone selling a used calculator?
      Comment(
        id: 'cm_4',
        postId: 'p_calculator',
        authorId: currentUserId,
        content: 'I have a spare fx-82. Not the 991, but it is yours for free.',
        createdAt: ago(minutes: 35),
        votes: 4,
      ),
      Comment(
        id: 'cm_5',
        postId: 'p_calculator',
        authorId: 'u_calc_dealer',
        content: 'That would work, thank you! I will message you.',
        createdAt: ago(minutes: 20),
        parentId: 'cm_4',
        votes: 1,
      ),
      // Dorm laundry broken again
      Comment(
        id: 'cm_6',
        postId: 'p_laundry',
        authorId: 'u_dormlord',
        content: 'Reported it this morning. They said a technician is coming.',
        createdAt: ago(hours: 3),
        votes: 6,
      ),
      Comment(
        id: 'cm_7',
        postId: 'p_laundry',
        authorId: 'u_tea_enjoyer',
        content: 'The machines in B10 are working if you need them today.',
        createdAt: ago(hours: 2),
        votes: 3,
      ),
      // Best CS310 resources?
      Comment(
        id: 'cm_8',
        postId: 'p_resources',
        authorId: currentUserId,
        content:
            'The official Flutter codelabs are great for layouts. Start '
            'with the "Basic Flutter layout" one.',
        createdAt: ago(hours: 1, minutes: 30),
        votes: 8,
      ),
      // Free concert tonight?
      Comment(
        id: 'cm_9',
        postId: 'p_concert',
        authorId: 'u_midterm_ghost',
        content: 'It is the music club. No registration, just show up early.',
        createdAt: ago(minutes: 50),
        votes: 7,
      ),
      // MATH201 midterm tips
      Comment(
        id: 'cm_10',
        postId: 'p_midterm_tips',
        authorId: 'u_lostinlib',
        content: 'Where can I find the past exams?',
        createdAt: ago(hours: 5),
        votes: 2,
      ),
      Comment(
        id: 'cm_11',
        postId: 'p_midterm_tips',
        authorId: 'u_coffee_addict',
        content: 'They are in the course folder on SUCourse.',
        createdAt: ago(hours: 4, minutes: 30),
        parentId: 'cm_10',
        votes: 3,
      ),
    ];
  }

  /// Upcoming events of the official clubs, a few days after [now].
  static List<ClubEvent> events(DateTime now) {
    DateTime inDays(int days, int hour, [int minute = 0]) {
      return DateTime(now.year, now.month, now.day + days, hour, minute);
    }

    return <ClubEvent>[
      ClubEvent(
        id: 'e_arduino',
        communityId: 'c_robotics',
        title: 'Intro to Arduino workshop',
        place: 'FENS L062',
        startsAt: inDays(2, 18, 30),
        goingCount: 23,
      ),
      ClubEvent(
        id: 'e_race',
        communityId: 'c_robotics',
        title: 'Line follower race',
        place: 'FENS atrium',
        startsAt: inDays(9, 14),
        goingCount: 41,
      ),
      ClubEvent(
        id: 'e_scifi',
        communityId: 'c_film',
        title: 'Sci-fi movie night',
        place: 'University Center cinema',
        startsAt: inDays(3, 20),
        goingCount: 57,
      ),
      ClubEvent(
        id: 'e_short_film',
        communityId: 'c_film',
        title: 'Short film workshop',
        place: 'FASS 1099',
        startsAt: inDays(10, 17),
        goingCount: 12,
      ),
    ];
  }

  /// Notifications of the current user. They point to the sample posts,
  /// comments and events above, e.g. calc_dealer's reply in cm_5.
  static List<AppNotification> notifications(DateTime now) {
    DateTime ago({int hours = 0, int minutes = 0}) {
      return now.subtract(Duration(hours: hours, minutes: minutes));
    }

    return <AppNotification>[
      AppNotification(
        id: 'n_reply_calculator',
        type: NotificationType.reply,
        actorId: 'u_calc_dealer',
        createdAt: ago(minutes: 20),
        postId: 'p_calculator',
        commentId: 'cm_5',
      ),
      AppNotification(
        id: 'n_upvote_textbook',
        type: NotificationType.upvote,
        actorId: 'u_midterm_ghost',
        createdAt: ago(hours: 1),
        postId: 'p_textbook',
      ),
      AppNotification(
        id: 'n_comment_laundry_tea',
        type: NotificationType.comment,
        actorId: 'u_tea_enjoyer',
        createdAt: ago(hours: 2),
        postId: 'p_laundry',
        commentId: 'cm_7',
      ),
      AppNotification(
        id: 'n_comment_laundry_dorm',
        type: NotificationType.comment,
        actorId: 'u_dormlord',
        createdAt: ago(hours: 3),
        postId: 'p_laundry',
        commentId: 'cm_6',
        isRead: true,
      ),
      AppNotification(
        id: 'n_event_race',
        type: NotificationType.event,
        actorId: 'u_dormlord',
        createdAt: ago(hours: 26),
        communityId: 'c_robotics',
        eventId: 'e_race',
        isRead: true,
      ),
      AppNotification(
        id: 'n_pinned_robotics',
        type: NotificationType.pinned,
        actorId: 'u_dormlord',
        createdAt: ago(hours: 29),
        postId: 'p_robotics_welcome',
        communityId: 'c_robotics',
        isRead: true,
      ),
    ];
  }
}
