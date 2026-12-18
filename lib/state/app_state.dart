import 'package:flutter/foundation.dart';

import '../data/sample_data.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/club_event.dart';
import '../models/comment.dart';
import '../models/poll.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../models/post_tag.dart';

/// How a list of posts is ordered.
enum PostSort {
  newest('New'),
  voteCount('Vote Count');

  const PostSort(this.label);
  final String label;
}

/// Which posts the Home Feed shows.
enum FeedScope {
  joined('Your communities'),
  all('All communities');

  const FeedScope(this.label);
  final String label;
}

/// What the search screen shows.
enum SearchFilter {
  all('All'),
  posts('Posts'),
  communities('Communities');

  const SearchFilter(this.label);
  final String label;
}

/// The single source of truth for the UI while the app runs on placeholder
/// data. It keeps everything in memory, so changes stay visible across
/// screens until the app is restarted. Widgets read it through
/// `AppStateScope.of(context)` and rebuild when [notifyListeners] is called.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) {
    final DateTime start = now ?? DateTime.now();
    _users = SampleData.users();
    _communities = SampleData.communities();
    _posts = SampleData.posts(start);
    _comments = SampleData.comments(start);
    _events = SampleData.events(start);
    _notifications = SampleData.notifications(start);
  }

  late List<AppUser> _users;
  late List<Community> _communities;
  late List<Post> _posts;
  late List<Comment> _comments;
  late List<ClubEvent> _events;
  late List<AppNotification> _notifications;

  /// Notification types the user turned off in the notification settings.
  Set<NotificationType> _mutedNotificationTypes = <NotificationType>{};

  /// Ids of the posts the current user saved, most recently saved first.
  List<String> _savedPostIds = <String>[];

  int _tabIndex = 0;
  int _nextId = 1;

  // ---------------------------------------------------------------- tabs

  /// Selected tab of the bottom navigation bar
  /// (0 Home, 1 Communities, 2 Profile; see `AppBottomNav`).
  int get tabIndex => _tabIndex;

  void selectTab(int index) {
    if (index == _tabIndex) return;
    _tabIndex = index;
    notifyListeners();
  }

  // --------------------------------------------------------------- users

  AppUser get currentUser => userById(SampleData.currentUserId);

  AppUser userById(String id) {
    return _users.firstWhere(
      (AppUser user) => user.id == id,
      orElse: () => AppUser(
        id: id,
        username: 'deleted_user',
        email: '',
        joinedAt: DateTime(2026),
      ),
    );
  }

  /// Called from the login form. Authentication is UI-only in Step 2.2,
  /// so this only puts the typed email on the placeholder user. The email
  /// decides whether the user is a student or alumni.
  void signIn({required String email}) {
    updateProfile(username: currentUser.username, email: email);
  }

  /// Called from the sign-up form. Authentication is UI-only in Step 2.2,
  /// so this only renames the placeholder user.
  void updateProfile({required String username, required String email}) {
    _users = <AppUser>[
      for (final AppUser user in _users)
        if (user.id == SampleData.currentUserId)
          user.copyWith(username: username, email: email)
        else
          user,
    ];
    notifyListeners();
  }

  // --------------------------------------------------------- communities

  List<Community> get communities => List<Community>.unmodifiable(_communities);

  Community? communityById(String id) {
    for (final Community community in _communities) {
      if (community.id == id) return community;
    }
    return null;
  }

  /// Whether the current user runs the community.
  bool isAdminOf(String communityId) {
    return communityById(communityId)?.isAdmin(SampleData.currentUserId) ??
        false;
  }

  /// Communities the user can write a post in: every public one, and the
  /// private ones the user is a member of.
  List<Community> get postableCommunities => <Community>[
    for (final Community community in _communities)
      if (community.canSeePosts) community,
  ];

  /// Joins the community, or leaves it if the user already joined. For a
  /// private community the user is not in, it sends a join request to the
  /// admins instead, or takes the request back.
  void toggleJoin(String communityId) {
    _updateCommunity(communityId, (Community community) {
      if (community.isPrivate && !community.isJoined) {
        return community.copyWith(isRequested: !community.isRequested);
      }
      return community.copyWith(
        isJoined: !community.isJoined,
        memberCount: community.memberCount + (community.isJoined ? -1 : 1),
      );
    });
  }

  // ------------------------------------------------- members and admins

  /// Known members of the community, admins first. Includes the current
  /// user when they joined.
  List<AppUser> members(String communityId) {
    final Community? community = communityById(communityId);
    if (community == null) return <AppUser>[];
    final Set<String> ids = <String>{
      if (community.isJoined) SampleData.currentUserId,
      ...community.adminIds,
      ...community.memberIds,
    };
    return <AppUser>[
      for (final String id in ids)
        if (community.isAdmin(id)) userById(id),
      for (final String id in ids)
        if (!community.isAdmin(id)) userById(id),
    ];
  }

  /// People waiting to join a private community. Only its admins see them.
  List<AppUser> joinRequests(String communityId) {
    final Community? community = communityById(communityId);
    if (community == null || !isAdminOf(communityId)) return <AppUser>[];
    return <AppUser>[
      for (final String id in community.requestIds) userById(id),
    ];
  }

  /// Accepts or declines a join request. Only admins can do this.
  void answerJoinRequest(
    String communityId,
    String userId, {
    required bool accept,
  }) {
    if (!isAdminOf(communityId)) return;
    _updateCommunity(communityId, (Community community) {
      if (!community.requestIds.contains(userId)) return community;
      return community.copyWith(
        requestIds: <String>[
          for (final String id in community.requestIds)
            if (id != userId) id,
        ],
        memberIds: accept
            ? <String>[...community.memberIds, userId]
            : community.memberIds,
        memberCount: community.memberCount + (accept ? 1 : 0),
      );
    });
  }

  /// Gives a member the admin role, or takes it away. Only admins can do
  /// this, and the last admin cannot be removed.
  void setAdmin(String communityId, String userId, {required bool admin}) {
    if (!isAdminOf(communityId)) return;
    _updateCommunity(communityId, (Community community) {
      final bool isMember = members(
        communityId,
      ).any((AppUser user) => user.id == userId);
      if (!isMember || community.isAdmin(userId) == admin) return community;
      if (!admin && community.adminIds.length == 1) return community;
      return community.copyWith(
        adminIds: admin
            ? <String>[...community.adminIds, userId]
            : <String>[
                for (final String id in community.adminIds)
                  if (id != userId) id,
              ],
      );
    });
  }

  /// Removes another member from the community. Only admins can do this,
  /// and admins have to lose their role first.
  void removeMember(String communityId, String userId) {
    if (!isAdminOf(communityId) || userId == SampleData.currentUserId) return;
    _updateCommunity(communityId, (Community community) {
      if (!community.memberIds.contains(userId) || community.isAdmin(userId)) {
        return community;
      }
      return community.copyWith(
        memberIds: <String>[
          for (final String id in community.memberIds)
            if (id != userId) id,
        ],
        memberCount: community.memberCount - 1,
      );
    });
  }

  void _updateCommunity(
    String communityId,
    Community Function(Community community) update,
  ) {
    _communities = <Community>[
      for (final Community community in _communities)
        if (community.id == communityId) update(community) else community,
    ];
    notifyListeners();
  }

  // -------------------------------------------------------------- events

  /// Events of one club, the soonest first.
  List<ClubEvent> events(String communityId) {
    return <ClubEvent>[
      for (final ClubEvent event in _events)
        if (event.communityId == communityId) event,
    ]..sort((ClubEvent a, ClubEvent b) => a.startsAt.compareTo(b.startsAt));
  }

  ClubEvent? eventById(String id) {
    for (final ClubEvent event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  /// Adds an event to a club. Only the club's admins can do this, for
  /// anyone else nothing happens and null is returned.
  ClubEvent? addEvent({
    required String communityId,
    required String title,
    required String place,
    required DateTime startsAt,
  }) {
    if (!isAdminOf(communityId)) return null;
    final ClubEvent event = ClubEvent(
      id: 'e_new_${_nextId++}',
      communityId: communityId,
      title: title.trim(),
      place: place.trim(),
      startsAt: startsAt,
    );
    _events = <ClubEvent>[..._events, event];
    notifyListeners();
    return event;
  }

  /// "I'm going", or takes it back.
  void toggleGoing(String eventId) {
    _events = <ClubEvent>[
      for (final ClubEvent event in _events)
        if (event.id == eventId)
          event.copyWith(isGoing: !event.isGoing)
        else
          event,
    ];
    notifyListeners();
  }

  // --------------------------------------------------------------- posts

  /// Posts of one community, or of all communities when [communityId] is
  /// null, ordered by [sort]. Pass [tag] to keep only posts with that tag.
  /// On a community page the pinned posts come first.
  List<Post> posts({
    String? communityId,
    PostSort sort = PostSort.newest,
    PostTag? tag,
  }) {
    final List<Post> result = <Post>[
      for (final Post post in _posts)
        if ((communityId == null || post.communityId == communityId) &&
            (tag == null || post.tag == tag))
          post,
    ];
    _sortPosts(result, sort);
    if (communityId == null) return result;
    return <Post>[
      ...result.where((Post post) => post.isPinned),
      ...result.where((Post post) => !post.isPinned),
    ];
  }

  /// Posts for the Home Feed. With [FeedScope.joined] only posts from
  /// communities the user joined are shown, plus the user's own posts, so a
  /// post the user just shared always lands on their feed.
  List<Post> homeFeed({
    FeedScope scope = FeedScope.joined,
    PostSort sort = PostSort.newest,
    PostTag? tag,
  }) {
    final List<Post> all = posts(sort: sort, tag: tag);
    if (scope == FeedScope.all) return all;
    final Set<String> joined = <String>{
      for (final Community community in _communities)
        if (community.isJoined) community.id,
    };
    return <Post>[
      for (final Post post in all)
        if (joined.contains(post.communityId) || isOwnPost(post)) post,
    ];
  }

  /// Whether the user joined at least one community.
  bool get hasJoinedCommunities =>
      _communities.any((Community community) => community.isJoined);

  Post? postById(String id) {
    for (final Post post in _posts) {
      if (post.id == id) return post;
    }
    return null;
  }

  bool isOwnPost(Post post) => post.authorId == SampleData.currentUserId;

  /// Posts written by the current user, newest first.
  List<Post> get myPosts => postsBy(SampleData.currentUserId);

  /// Posts written by [userId], newest first. Used on profiles.
  List<Post> postsBy(String userId) {
    final List<Post> result = <Post>[
      for (final Post post in _posts)
        if (post.authorId == userId) post,
    ];
    _sortPosts(result, PostSort.newest);
    return result;
  }

  Post addPost({
    required String communityId,
    required String title,
    required String content,
    String? imageUrl,
    PostTag? tag,
    Poll? poll,
  }) {
    final Post post = Post(
      id: 'p_new_${_nextId++}',
      communityId: communityId,
      authorId: SampleData.currentUserId,
      title: title.trim(),
      content: content.trim(),
      createdAt: DateTime.now(),
      imageUrl: imageUrl,
      tag: tag,
      poll: poll,
    );
    _posts = <Post>[post, ..._posts];
    notifyListeners();
    return post;
  }

  /// Saves an edited post. A null [imageUrl] or [tag] removes it. Changing
  /// the tag clears the solved mark, because it belonged to the old tag.
  void updatePost(
    String postId, {
    required String communityId,
    required String title,
    required String content,
    String? imageUrl,
    PostTag? tag,
  }) {
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id == postId)
          post.copyWith(
            communityId: communityId,
            title: title.trim(),
            content: content.trim(),
            imageUrl: imageUrl,
            removeImage: imageUrl == null,
            tag: tag,
            removeTag: tag == null,
            isSolved: post.isSolved && post.tag == tag,
            isPinned: post.isPinned && post.communityId == communityId,
          )
        else
          post,
    ];
    notifyListeners();
  }

  /// Votes for option [index] of the post's poll, moves the vote there, or
  /// takes it back when the same option is tapped again.
  void votePoll(String postId, int index) {
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id == postId && post.poll != null)
          post.copyWith(poll: post.poll!.choose(index))
        else
          post,
    ];
    notifyListeners();
  }

  /// Pins the post to the top of its community page, or unpins it. Only
  /// admins of the community can do this.
  void togglePinned(String postId) {
    final Post? target = postById(postId);
    if (target == null || !isAdminOf(target.communityId)) return;
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id == postId)
          post.copyWith(isPinned: !post.isPinned)
        else
          post,
    ];
    notifyListeners();
  }

  /// Marks the user's own post solved (or sold / found), or takes the mark
  /// back. Does nothing when the post's tag cannot be solved.
  void toggleSolved(String postId) {
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id == postId && (post.tag?.canBeSolved ?? false))
          post.copyWith(isSolved: !post.isSolved)
        else
          post,
    ];
    notifyListeners();
  }

  bool isSaved(String postId) => _savedPostIds.contains(postId);

  /// Saves the post for later, or takes it out of the saved list.
  void toggleSaved(String postId) {
    _savedPostIds = isSaved(postId)
        ? <String>[
            for (final String id in _savedPostIds)
              if (id != postId) id,
          ]
        : <String>[postId, ..._savedPostIds];
    notifyListeners();
  }

  /// Posts the current user saved, most recently saved first.
  List<Post> get savedPosts {
    return <Post>[
      for (final String id in _savedPostIds)
        if (postById(id) case final Post post) post,
    ];
  }

  /// Removes the post and all of its comments.
  void deletePost(String postId) {
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id != postId) post,
    ];
    _savedPostIds = <String>[
      for (final String id in _savedPostIds)
        if (id != postId) id,
    ];
    _comments = <Comment>[
      for (final Comment comment in _comments)
        if (comment.postId != postId) comment,
    ];
    notifyListeners();
  }

  /// [direction] is 1 for the up arrow and -1 for the down arrow.
  /// Tapping the same arrow again removes the vote.
  void votePost(String postId, int direction) {
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.id == postId)
          post.copyWith(userVote: post.userVote == direction ? 0 : direction)
        else
          post,
    ];
    notifyListeners();
  }

  // ------------------------------------------------------------ comments

  /// Comments of a post in display order: every top-level comment is
  /// followed by its replies, both oldest first.
  List<Comment> commentsForPost(String postId) {
    final List<Comment> all = <Comment>[
      for (final Comment comment in _comments)
        if (comment.postId == postId) comment,
    ]..sort((Comment a, Comment b) => a.createdAt.compareTo(b.createdAt));

    final List<Comment> ordered = <Comment>[];
    for (final Comment comment in all) {
      if (comment.isReply) continue;
      ordered.add(comment);
      ordered.addAll(
        all.where((Comment reply) => reply.parentId == comment.id),
      );
    }
    return ordered;
  }

  Comment? commentById(String id) {
    for (final Comment comment in _comments) {
      if (comment.id == id) return comment;
    }
    return null;
  }

  int commentCount(String postId) {
    return _comments.where((Comment c) => c.postId == postId).length;
  }

  /// Comments written by the current user, newest first.
  List<Comment> get myComments => commentsBy(SampleData.currentUserId);

  /// Comments written by [userId], newest first. Used on profiles.
  List<Comment> commentsBy(String userId) {
    return <Comment>[
      for (final Comment comment in _comments)
        if (comment.authorId == userId) comment,
    ]..sort((Comment a, Comment b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Adds a comment by the current user. When [replyTo] is given the new
  /// comment is shown as a reply. Replies stay one level deep, so replying
  /// to a reply attaches the comment to the same parent.
  void addComment({
    required String postId,
    required String content,
    Comment? replyTo,
  }) {
    final Comment comment = Comment(
      id: 'cm_new_${_nextId++}',
      postId: postId,
      authorId: SampleData.currentUserId,
      content: content.trim(),
      createdAt: DateTime.now(),
      parentId: replyTo == null ? null : (replyTo.parentId ?? replyTo.id),
    );
    _comments = <Comment>[..._comments, comment];
    notifyListeners();
  }

  bool isOwnComment(Comment comment) =>
      comment.authorId == SampleData.currentUserId;

  /// Replaces the text of one of the current user's comments and marks it
  /// as edited. Empty text and other users' comments are ignored.
  void editComment(String commentId, String content) {
    final String text = content.trim();
    if (text.isEmpty) return;
    _comments = <Comment>[
      for (final Comment comment in _comments)
        if (comment.id == commentId && isOwnComment(comment))
          comment.copyWith(content: text, editedAt: DateTime.now())
        else
          comment,
    ];
    notifyListeners();
  }

  /// Removes one of the current user's comments. Deleting a top-level
  /// comment also removes the replies under it.
  void deleteComment(String commentId) {
    final Comment? target = _comments
        .where((Comment c) => c.id == commentId)
        .firstOrNull;
    if (target == null || !isOwnComment(target)) return;
    _comments = <Comment>[
      for (final Comment comment in _comments)
        if (comment.id != commentId && comment.parentId != commentId) comment,
    ];
    notifyListeners();
  }

  void voteComment(String commentId, int direction) {
    _comments = <Comment>[
      for (final Comment comment in _comments)
        if (comment.id == commentId)
          comment.copyWith(
            userVote: comment.userVote == direction ? 0 : direction,
          )
        else
          comment,
    ];
    notifyListeners();
  }

  // ------------------------------------------------------- notifications

  /// Notifications of the current user, newest first. Ones that point to a
  /// post, comment or event that was deleted are left out, so every entry
  /// still opens something. Types turned off in the notification settings
  /// are left out too.
  List<AppNotification> get notifications {
    return <AppNotification>[
      for (final AppNotification notification in _notifications)
        if (_targetExists(notification) &&
            isNotificationTypeEnabled(notification.type))
          notification,
    ]..sort(
      (AppNotification a, AppNotification b) =>
          b.createdAt.compareTo(a.createdAt),
    );
  }

  /// Number shown on the bell in the app bar.
  int get unreadNotificationCount {
    return notifications
        .where((AppNotification notification) => !notification.isRead)
        .length;
  }

  /// Called when a notification is opened.
  void markNotificationRead(String notificationId) {
    _setRead((AppNotification n) => n.id == notificationId && !n.isRead);
  }

  /// Whether notifications of [type] are shown. All types are on until the
  /// user turns one off.
  bool isNotificationTypeEnabled(NotificationType type) =>
      !_mutedNotificationTypes.contains(type);

  /// Turns one type of notification on or off. Turning a type off hides its
  /// notifications and removes them from the count on the bell; turning it
  /// back on shows them again.
  void setNotificationTypeEnabled(NotificationType type, bool enabled) {
    if (isNotificationTypeEnabled(type) == enabled) return;
    _mutedNotificationTypes = <NotificationType>{
      ..._mutedNotificationTypes.where((NotificationType t) => t != type),
      if (!enabled) type,
    };
    notifyListeners();
  }

  void markAllNotificationsRead() {
    _setRead((AppNotification n) => !n.isRead);
  }

  void _setRead(bool Function(AppNotification) test) {
    if (!_notifications.any(test)) return;
    _notifications = <AppNotification>[
      for (final AppNotification notification in _notifications)
        if (test(notification))
          notification.copyWith(isRead: true)
        else
          notification,
    ];
    notifyListeners();
  }

  bool _targetExists(AppNotification notification) {
    final String? postId = notification.postId;
    final String? commentId = notification.commentId;
    final String? eventId = notification.eventId;
    return (postId == null || postById(postId) != null) &&
        (commentId == null || commentById(commentId) != null) &&
        (eventId == null || eventById(eventId) != null);
  }

  // -------------------------------------------------------------- search

  /// Posts whose title, content, community or author matches [query].
  /// An empty query returns every post, newest first.
  List<Post> searchPosts(String query) {
    final String q = query.trim().toLowerCase();
    final List<Post> result = <Post>[
      for (final Post post in _posts)
        if (q.isEmpty || _postMatches(post, q)) post,
    ];
    _sortPosts(result, PostSort.newest);
    return result;
  }

  /// Communities whose name or description matches [query].
  List<Community> searchCommunities(String query) {
    final String q = query.trim().toLowerCase();
    return <Community>[
      for (final Community community in _communities)
        if (q.isEmpty ||
            community.displayName.toLowerCase().contains(q) ||
            community.description.toLowerCase().contains(q))
          community,
    ];
  }

  bool _postMatches(Post post, String q) {
    final String community = communityById(post.communityId)?.displayName ?? '';
    final String author = userById(post.authorId).username;
    return post.title.toLowerCase().contains(q) ||
        post.content.toLowerCase().contains(q) ||
        community.toLowerCase().contains(q) ||
        author.toLowerCase().contains(q);
  }

  void _sortPosts(List<Post> list, PostSort sort) {
    switch (sort) {
      case PostSort.newest:
        list.sort((Post a, Post b) => b.createdAt.compareTo(a.createdAt));
      case PostSort.voteCount:
        list.sort((Post a, Post b) {
          final int byScore = b.score.compareTo(a.score);
          return byScore != 0 ? byScore : b.createdAt.compareTo(a.createdAt);
        });
    }
  }
}
