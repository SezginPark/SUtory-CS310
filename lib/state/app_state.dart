import 'dart:async';
import 'dart:math' show pow;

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
import '../models/report_record.dart';
import '../services/community_service.dart';
import '../services/post_service.dart';
import '../services/push_service.dart';
import '../services/user_service.dart';
import '../utils/app_admin.dart';

/// How a list of posts is ordered.
enum PostSort {
  newest('New'),
  hot('Hot'),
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

/// Where data loaded from the database is: still loading, ready to show,
/// or failed with an error message.
enum LoadStatus { loading, ready, error }

/// What the search screen shows.
enum SearchFilter {
  all('All'),
  posts('Posts'),
  communities('Communities');

  const SearchFilter(this.label);
  final String label;
}

/// The single source of truth for the UI. Widgets read it through
/// `AppStateScope.of(context)` and rebuild when [notifyListeners] is called.
///
/// It starts with the sample data. When the app has a [PostService] and a
/// user logs in ([connectUser]), the posts and comments in Firestore are
/// added and kept up to date, and the user's new posts, comments and votes
/// are saved there. Without a [PostService] (in the tests) everything stays
/// in memory.
class AppState extends ChangeNotifier {
  AppState({
    DateTime? now,
    PostService? postService,
    CommunityService? communityService,
    PushService? pushService,
    UserService? userService,
    Future<AppUser?> Function(String userId)? loadUser,
  }) : _postService = postService,
       _communityService = communityService,
       _pushService = pushService,
       _userService = userService,
       _loadUser = loadUser {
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

  /// Users the current user blocked (see [setBlocked]).
  Set<String> _blockedUserIds = <String>{};

  /// Posts the current user hid (see [setPostHidden]).
  Set<String> _hiddenPostIds = <String>{};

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

  // ----------------------------------------------------------- firestore

  final PostService? _postService;

  /// Registers the phone for push notifications after login.
  final PushService? _pushService;

  /// Keeps the user's saved posts and the events they are going to.
  final UserService? _userService;

  /// Loads the profile of a user who wrote a post or comment in Firestore.
  final Future<AppUser?> Function(String userId)? _loadUser;

  StreamSubscription<List<Post>>? _postsSubscription;
  StreamSubscription<List<Comment>>? _commentsSubscription;
  StreamSubscription<List<AppNotification>>? _notificationsSubscription;
  StreamSubscription<List<ReportRecord>>? _reportsSubscription;
  StreamSubscription<Set<String>>? _bansSubscription;
  StreamSubscription<List<AppUser>>? _allUsersSubscription;
  bool _disposed = false;

  /// Users an app moderator banned (`bans/{uid}`). Their posts and
  /// comments are hidden, and they cannot use the app.
  Set<String> _bannedUserIds = <String>{};

  /// Every profile, for the Users list of the Admin panel. Only loaded for
  /// moderators.
  List<AppUser> _allUsers = <AppUser>[];

  /// Whether the current user is an app moderator (see [isModerator]).
  bool _isModerator = false;

  /// Every report, for the Moderation page. Only loaded for moderators.
  List<ReportRecord> _reports = <ReportRecord>[];

  /// Firebase id of the signed-in user, set by [connectUser].
  String? _userId;

  /// Posts and comments that are stored in Firestore. Only these are saved
  /// back; the sample posts stay on the phone.
  Set<String> _remotePostIds = <String>{};
  Set<String> _remoteCommentIds = <String>{};
  Set<String> _remoteNotificationIds = <String>{};

  /// Users whose profile was already asked for.
  final Set<String> _requestedUserIds = <String>{};

  /// Id of the current user: the Firebase id after [connectUser],
  /// otherwise the placeholder user of the sample data.
  String get currentUserId => _userId ?? SampleData.currentUserId;

  /// Whether posts and comments are read from and saved to Firestore.
  bool get isConnected => _userId != null;

  /// Called after login. Makes [profile] the current user and starts
  /// listening to the posts, comments and the user's notifications in
  /// Firestore, so a new post shows up on every phone right away. The
  /// communities are loaded from Firestore too. Does nothing without a
  /// [PostService] or a [CommunityService].
  void connectUser(AppUser profile) {
    if (_postService == null && _communityService == null) return;
    _userId = profile.id;
    _putUser(profile);
    _connectCommunities(profile.id);
    _loadLibrary(profile.id);
    _watchBans();
    // The admin account is always a moderator (see AppAdmin); others are
    // looked up below.
    _isModerator = AppAdmin.isAdminEmail(profile.email);
    final PostService? service = _postService;
    if (service == null) {
      notifyListeners();
      return;
    }
    _postsSubscription?.cancel();
    _commentsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    _reportsSubscription?.cancel();
    _allUsersSubscription?.cancel();
    _reports = <ReportRecord>[];
    _allUsers = <AppUser>[];
    // The sample notifications are about the placeholder user. A real
    // account sees only its own notifications, which come from Firestore.
    _notifications = <AppNotification>[];
    _remoteNotificationIds = <String>{};
    _postsSubscription = service
        .watchPosts(userId: profile.id)
        .listen(_onRemotePosts, onError: _onRemoteError);
    _commentsSubscription = service
        .watchComments(userId: profile.id)
        .listen(_onRemoteComments, onError: _onRemoteError);
    _notificationsSubscription = service
        .watchNotifications(userId: profile.id)
        .listen(_onRemoteNotifications, onError: _onRemoteError);
    final PushService? push = _pushService;
    if (push != null) unawaited(_runSave(() => push.register(profile.id)));
    if (_isModerator) {
      _becomeModerator(service);
    } else {
      _checkModerator(service, profile.id);
    }
    notifyListeners();
  }

  /// Keeps [_bannedUserIds] up to date.
  void _watchBans() {
    final UserService? service = _userService;
    _bansSubscription?.cancel();
    _bansSubscription = null;
    _bannedUserIds = <String>{};
    if (service == null) return;
    _bansSubscription = service.watchBannedUserIds().listen((Set<String> ids) {
      _bannedUserIds = ids;
      notifyListeners();
    }, onError: _onRemoteError);
  }

  /// Makes the user a moderator and starts listening to the reports, so a
  /// new report shows up on the Admin panel right away, and to the users.
  void _becomeModerator(PostService service) {
    _isModerator = true;
    _reportsSubscription?.cancel();
    _reportsSubscription = service.watchReports().listen((
      List<ReportRecord> reports,
    ) {
      _reports = reports;
      notifyListeners();
    }, onError: _onRemoteError);
    final UserService? users = _userService;
    if (users != null) {
      _allUsersSubscription?.cancel();
      _allUsersSubscription = users.watchAllUsers().listen((
        List<AppUser> list,
      ) {
        _allUsers = list;
        for (final AppUser user in list) {
          _putUser(user);
        }
        notifyListeners();
      }, onError: _onRemoteError);
    }
  }

  /// Finds out whether the user is an app moderator, and if so loads the
  /// reports for the Moderation page.
  void _checkModerator(PostService service, String userId) {
    unawaited(() async {
      try {
        final bool moderator = await service.isModerator(userId);
        if (_disposed || _userId != userId || !moderator) return;
        _becomeModerator(service);
        notifyListeners();
      } catch (error) {
        _onRemoteError(error);
      }
    }());
  }

  /// Loads the posts the user saved, the events they are going to and the
  /// notification types they turned off. What was set on this phone before
  /// login is dropped, because it belonged to nobody; anything the user
  /// changes while the lists load is kept.
  void _loadLibrary(String userId) {
    final UserService? service = _userService;
    if (service == null) return;
    _savedPostIds = <String>[];
    _mutedNotificationTypes = <NotificationType>{};
    _blockedUserIds = <String>{};
    _hiddenPostIds = <String>{};
    _events = <ClubEvent>[
      for (final ClubEvent event in _events) event.copyWith(isGoing: false),
    ];
    unawaited(() async {
      try {
        final UserLibrary library = await service.loadLibrary(userId);
        if (_disposed || _userId != userId) return;
        _savedPostIds = <String>[
          ..._savedPostIds,
          for (final String id in library.savedPostIds)
            if (!_savedPostIds.contains(id)) id,
        ];
        final Set<String> going = library.goingEventIds.toSet();
        _events = <ClubEvent>[
          for (final ClubEvent event in _events)
            going.contains(event.id) ? event.copyWith(isGoing: true) : event,
        ];
        // Names a newer version of the app may add are skipped.
        final Map<String, NotificationType> types = NotificationType.values
            .asNameMap();
        _mutedNotificationTypes = <NotificationType>{
          ..._mutedNotificationTypes,
          for (final String name in library.mutedNotificationTypes)
            if (types[name] case final NotificationType type) type,
        };
        _blockedUserIds = <String>{
          ..._blockedUserIds,
          ...library.blockedUserIds,
        };
        _loadAuthors(library.blockedUserIds);
        _hiddenPostIds = <String>{..._hiddenPostIds, ...library.hiddenPostIds};
        notifyListeners();
      } catch (error) {
        _onRemoteError(error);
      }
    }());
  }

  /// Saves a change of the user's own lists without waiting for it.
  void _saveLibrary(Future<void> Function(UserService service, String uid) w) {
    final UserService? service = _userService;
    final String? userId = _userId;
    if (service == null || userId == null) return;
    unawaited(_runSave(() => w(service, userId)));
  }

  /// New list of posts from Firestore. It replaces the earlier Firestore
  /// posts; the sample posts stay.
  void _onRemotePosts(List<Post> remote) {
    final Set<String> ids = <String>{for (final Post post in remote) post.id};
    _posts = <Post>[
      ...remote,
      for (final Post post in _posts)
        if (!ids.contains(post.id) && !_remotePostIds.contains(post.id)) post,
    ];
    _remotePostIds = ids;
    _loadAuthors(remote.map((Post post) => post.authorId));
    notifyListeners();
  }

  /// New list of comments from Firestore, handled like [_onRemotePosts].
  void _onRemoteComments(List<Comment> remote) {
    final Set<String> ids = <String>{
      for (final Comment comment in remote) comment.id,
    };
    _comments = <Comment>[
      ...remote,
      for (final Comment comment in _comments)
        if (!ids.contains(comment.id) &&
            !_remoteCommentIds.contains(comment.id))
          comment,
    ];
    _remoteCommentIds = ids;
    _loadAuthors(remote.map((Comment comment) => comment.authorId));
    notifyListeners();
  }

  /// New list of the user's notifications from Firestore, handled like
  /// [_onRemotePosts]. The sample notifications stay.
  void _onRemoteNotifications(List<AppNotification> remote) {
    final Set<String> ids = <String>{
      for (final AppNotification notification in remote) notification.id,
    };
    _notifications = <AppNotification>[
      ...remote,
      for (final AppNotification notification in _notifications)
        if (!ids.contains(notification.id) &&
            !_remoteNotificationIds.contains(notification.id))
          notification,
    ];
    _remoteNotificationIds = ids;
    _loadAuthors(remote.map((AppNotification n) => n.actorId));
    notifyListeners();
  }

  /// Sends a notification about something the current user did to
  /// [recipientId]. Nothing is sent to the user themselves. The [id] is
  /// fixed for each event, so doing the same thing twice (e.g. upvoting,
  /// taking it back and upvoting again) does not notify twice.
  void _notify(
    String recipientId,
    NotificationType type, {
    required String id,
    String? postId,
    String? commentId,
  }) {
    if (!isConnected || recipientId == currentUserId) return;
    final AppNotification notification = AppNotification(
      id: id,
      type: type,
      actorId: currentUserId,
      createdAt: DateTime.now(),
      postId: postId,
      commentId: commentId,
    );
    _save((PostService s) => s.sendNotification(recipientId, notification));
  }

  /// Tells the author of the post that it got a comment, and the author of
  /// the parent comment that it got a reply.
  void _notifyAboutComment(Comment comment) {
    final Post? post = postById(comment.postId);
    final String? parentId = comment.parentId;
    final Comment? parent = parentId == null ? null : commentById(parentId);
    if (parent != null) {
      _notify(
        parent.authorId,
        NotificationType.reply,
        id: 'reply_${comment.id}',
        postId: comment.postId,
        commentId: comment.id,
      );
    }
    // The post's author already got the reply notification if they wrote
    // the parent comment.
    if (post != null && post.authorId != parent?.authorId) {
      _notify(
        post.authorId,
        NotificationType.comment,
        id: 'comment_${comment.id}',
        postId: post.id,
        commentId: comment.id,
      );
    }
  }

  void _onRemoteError(Object error) {
    // The screen keeps showing the last data; the next snapshot fixes it.
    debugPrint('Firestore error: $error');
  }

  /// Loads the profiles of these users if they are not known yet, e.g. the
  /// people the user has chats with.
  void loadUsers(Iterable<String> userIds) => _loadAuthors(userIds);

  /// Loads the profiles of authors that are not known yet, so their posts
  /// show the right username instead of "deleted_user".
  void _loadAuthors(Iterable<String> userIds) {
    final Future<AppUser?> Function(String userId)? load = _loadUser;
    if (load == null) return;
    for (final String id in userIds.toSet()) {
      if (_requestedUserIds.contains(id)) continue;
      if (_users.any((AppUser user) => user.id == id)) continue;
      _requestedUserIds.add(id);
      unawaited(_loadAuthor(load, id));
    }
  }

  Future<void> _loadAuthor(
    Future<AppUser?> Function(String userId) load,
    String id,
  ) async {
    try {
      final AppUser? user = await load(id);
      if (user == null || _disposed) return;
      _putUser(user);
      notifyListeners();
    } catch (error) {
      // Try again with the next snapshot.
      _requestedUserIds.remove(id);
      _onRemoteError(error);
    }
  }

  /// Adds the user, or replaces the one with the same id.
  void _putUser(AppUser user) {
    _users = <AppUser>[
      for (final AppUser other in _users)
        if (other.id != user.id) other,
      user,
    ];
  }

  /// Runs a Firestore write without waiting for it. The screen already
  /// shows the change, and the next snapshot brings the saved version.
  void _save(Future<void> Function(PostService service) write) {
    final PostService? service = _postService;
    if (service == null || !isConnected) return;
    unawaited(_runSave(() => write(service)));
  }

  Future<void> _runSave(Future<void> Function() write) async {
    try {
      await write();
    } catch (error) {
      _onRemoteError(error);
    }
  }

  /// Saves the local copy of a Firestore post, e.g. after it was edited.
  void _saveRemotePost(String postId) {
    final Post? post = postById(postId);
    if (post == null || !_remotePostIds.contains(postId)) return;
    _save((PostService service) => service.savePost(post));
  }

  @override
  void dispose() {
    _disposed = true;
    _communitiesSubscription?.cancel();
    _postsSubscription?.cancel();
    _commentsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    _reportsSubscription?.cancel();
    _bansSubscription?.cancel();
    _allUsersSubscription?.cancel();
    super.dispose();
  }

  // --------------------------------------------------------------- users

  AppUser get currentUser => userById(currentUserId);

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
        // The communities still use the sample user's id for the current
        // user, so that entry gets the real name too.
        if (user.id == currentUserId || user.id == SampleData.currentUserId)
          user.copyWith(username: username, email: email)
        else
          user,
    ];
    notifyListeners();
  }

  /// Saves the bio and profile photo from Edit profile. The profile shows
  /// them at once; when signed in they are also saved in the user's
  /// document so others see them.
  Future<void> saveProfileDetails({
    required String bio,
    required String photo,
  }) async {
    _users = <AppUser>[
      for (final AppUser user in _users)
        if (user.id == currentUserId || user.id == SampleData.currentUserId)
          user.copyWith(bio: bio, photo: photo)
        else
          user,
    ];
    notifyListeners();
    final UserService? service = _userService;
    final String? uid = _userId;
    if (service == null || uid == null) return;
    await service.saveProfileDetails(uid, bio: bio, photo: photo);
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
    return communityById(communityId)?.isAdmin(currentUserId) ?? false;
  }

  /// Communities the user can write a post in: only the ones they joined.
  /// Public communities can be read without joining, but posting needs a
  /// membership, like on any forum.
  List<Community> get postableCommunities => <Community>[
    for (final Community community in _communities)
      if (community.isJoined) community,
  ];

  /// Whether the current user can write a post in the community.
  bool canPostIn(String communityId) =>
      communityById(communityId)?.isJoined ?? false;

  /// Whether the current user may read [post]. Posts of a private community
  /// are only for its members. While the communities are still loading
  /// nothing is known yet, so posts are hidden until they arrive; a post
  /// whose community no longer exists stays visible.
  bool canSeePost(Post post) {
    if (isBlocked(post.authorId)) return false;
    if (isBanned(post.authorId) && !_isModerator) return false;
    if (isPostHidden(post.id)) return false;
    if (!isOwnPost(post) &&
        _hiddenByReports(
          reportedByMe: post.reportedByMe,
          hidden: post.isHiddenByReports,
          communityId: post.communityId,
        )) {
      return false;
    }
    final Community? community = communityById(post.communityId);
    if (community == null) return _communitiesStatus == LoadStatus.ready;
    return canSeePostsIn(community);
  }

  /// Whether the posts of [community] are shown: a private community only
  /// to its members, and to the app moderators.
  bool canSeePostsIn(Community community) =>
      community.canSeePosts || _isModerator;

  /// Joins the community, or leaves it if the user already joined. For a
  /// private community the user is not in, it sends a join request to the
  /// admins instead, or takes the request back.
  ///
  /// The screen changes right away. When the communities come from
  /// Firestore the change is then saved there; if that fails it is undone
  /// and the future gives the error message to show. Otherwise it gives
  /// null.
  Future<String?> toggleJoin(String communityId) async {
    final Community? before = communityById(communityId);
    if (before == null) return null;
    final String userId = currentUserId;
    // An admin who leaves gives up the role, but the last admin has to
    // hand it to someone first, or nobody could answer join requests.
    final bool leavingAdmin = before.isJoined && before.isAdmin(userId);
    if (leavingAdmin && before.adminIds.length == 1) {
      return "You're the only admin of ${before.displayName}. Make another "
          'member an admin before leaving.';
    }
    _updateCommunity(communityId, (Community community) {
      if (community.isPrivate && !community.isJoined) {
        return community.copyWith(isRequested: !community.isRequested);
      }
      return community.copyWith(
        isJoined: !community.isJoined,
        memberCount: community.memberCount + (community.isJoined ? -1 : 1),
        adminIds: leavingAdmin
            ? <String>[
                for (final String id in community.adminIds)
                  if (id != userId) id,
              ]
            : null,
      );
    });
    final CommunityService? service = _connectedCommunityService;
    if (service == null) return null;
    try {
      if (before.isPrivate && !before.isJoined) {
        await service.setRequested(communityId, userId, !before.isRequested);
      } else {
        await service.setMember(communityId, userId, !before.isJoined);
        if (leavingAdmin) await service.setAdmin(communityId, userId, false);
      }
      return null;
    } catch (error) {
      if (_disposed) return null;
      // Undo, unless Firestore already sent a newer state.
      final Community? now = communityById(communityId);
      if (now != null &&
          (now.isJoined != before.isJoined ||
              now.isRequested != before.isRequested)) {
        _updateCommunity(
          communityId,
          (Community community) => community.copyWith(
            isJoined: before.isJoined,
            isRequested: before.isRequested,
            memberCount: before.memberCount,
            adminIds: before.adminIds,
          ),
        );
      }
      return error is CommunityException
          ? error.message
          : 'Could not save. Please try again.';
    }
  }

  /// Creates a community with the current user as its first member and
  /// admin, and returns it. The name must not be taken yet. When the
  /// communities come from Firestore the community is saved there; if that
  /// fails it is removed again and a [CommunityException] is thrown.
  Future<Community> createCommunity({
    required String name,
    required String description,
    bool isPrivate = false,
  }) async {
    final String cleanName = name.trim();
    if (isCommunityNameTaken(cleanName)) {
      throw const CommunityException('A community with this name exists.');
    }
    final CommunityService? service = _connectedCommunityService;
    final Community community = Community(
      id: service?.newCommunityId() ?? 'c_new_${_nextId++}',
      name: cleanName,
      description: description.trim(),
      memberCount: 1,
      isJoined: true,
      isPrivate: isPrivate,
      adminIds: <String>[currentUserId],
    );
    _communities = <Community>[..._communities, community];
    notifyListeners();
    if (service == null) return community;
    try {
      await service.createCommunity(community, creatorId: currentUserId);
      return community;
    } catch (error) {
      if (!_disposed) {
        _communities = <Community>[
          for (final Community other in _communities)
            if (other.id != community.id) other,
        ];
        notifyListeners();
      }
      if (error is CommunityException) rethrow;
      throw const CommunityException('Could not save. Please try again.');
    }
  }

  /// Whether a community already uses this name (case is ignored).
  bool isCommunityNameTaken(String name) {
    final String wanted = name.trim().toLowerCase();
    return _communities.any(
      (Community community) => community.name.toLowerCase() == wanted,
    );
  }

  // ------------------------------------------------- members and admins

  /// Known members of the community, admins first. Includes the current
  /// user when they joined.
  List<AppUser> members(String communityId) {
    final Community? community = communityById(communityId);
    if (community == null) return <AppUser>[];
    final Set<String> ids = <String>{
      if (community.isJoined) currentUserId,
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
    if (communityById(communityId)?.requestIds.contains(userId) ?? false) {
      _saveCommunity(
        (CommunityService service) => accept
            ? service.setMember(communityId, userId, true)
            : service.setRequested(communityId, userId, false),
      );
    }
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
      _saveCommunity(
        (CommunityService service) =>
            service.setAdmin(communityId, userId, admin),
      );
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
    if (!isAdminOf(communityId) || userId == currentUserId) return;
    _updateCommunity(communityId, (Community community) {
      if (!community.memberIds.contains(userId) || community.isAdmin(userId)) {
        return community;
      }
      _saveCommunity(
        (CommunityService service) =>
            service.setMember(communityId, userId, false),
      );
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

  // ------------------------------------------- communities in firestore

  final CommunityService? _communityService;
  StreamSubscription<List<Community>>? _communitiesSubscription;

  /// Whether the communities are loading, ready or failed to load. Without
  /// a [CommunityService] (in the tests) they are always ready.
  LoadStatus get communitiesStatus => _communitiesStatus;
  LoadStatus _communitiesStatus = LoadStatus.ready;

  /// Message to show when [communitiesStatus] is [LoadStatus.error].
  String? get communitiesError => _communitiesError;
  String? _communitiesError;

  /// The service, once a user is logged in and the communities come from
  /// Firestore.
  CommunityService? get _connectedCommunityService =>
      isConnected ? _communityService : null;

  /// Starts loading the communities from Firestore for [userId]. If the
  /// database has no communities yet, the sample communities are added
  /// first. From then on every change (a new member, a Join on another
  /// phone) replaces the list.
  void _connectCommunities(String userId) {
    final CommunityService? service = _communityService;
    if (service == null) return;
    _communitiesSubscription?.cancel();
    _communitiesSubscription = null;
    _communities = <Community>[];
    _communitiesStatus = LoadStatus.loading;
    _communitiesError = null;
    unawaited(_startCommunities(service, userId));
  }

  Future<void> _startCommunities(
    CommunityService service,
    String userId,
  ) async {
    try {
      await service.seedIfEmpty(_seedCommunities(userId));
    } catch (error) {
      if (!_disposed && _userId == userId) _onCommunitiesError(error);
      return;
    }
    // Another user may have logged in while the seed was running.
    if (_disposed || _userId != userId) return;
    _communitiesSubscription = service.watchCommunities(userId: userId).listen((
      List<Community> communities,
    ) {
      _communities = communities;
      _communitiesStatus = LoadStatus.ready;
      _communitiesError = null;
      notifyListeners();
    }, onError: _onCommunitiesError);
  }

  void _onCommunitiesError(Object error) {
    _onRemoteError(error);
    _communitiesStatus = LoadStatus.error;
    _communitiesError = error is CommunityException
        ? error.message
        : 'Could not load communities. Check your connection and try again.';
    notifyListeners();
  }

  /// Loads the communities again after an error ("Try again").
  void reloadCommunities() {
    final String? userId = _userId;
    if (userId == null || _communityService == null) return;
    _connectCommunities(userId);
    notifyListeners();
  }

  /// The sample communities, as the first data of a new database. The user
  /// who fills the database takes the place of the sample user, so they
  /// can try the admin features (for example accepting join requests).
  List<Community> _seedCommunities(String userId) {
    String swap(String id) => id == SampleData.currentUserId ? userId : id;
    return <Community>[
      for (final Community community in SampleData.communities())
        Community(
          id: community.id,
          name: community.name,
          description: community.description,
          memberCount: community.memberCount,
          isOfficial: community.isOfficial,
          isPrivate: community.isPrivate,
          adminIds: <String>[
            for (final String id in community.adminIds) swap(id),
          ],
          memberIds: <String>[
            for (final String id in community.memberIds) swap(id),
            if (community.isAdmin(SampleData.currentUserId) &&
                !community.memberIds.contains(SampleData.currentUserId))
              userId,
          ],
          requestIds: <String>[
            for (final String id in community.requestIds) swap(id),
          ],
        ),
    ];
  }

  /// Saves a change of a community without waiting for it. The screen
  /// already shows the change, and the next snapshot brings the saved one.
  void _saveCommunity(Future<void> Function(CommunityService service) write) {
    final CommunityService? service = _connectedCommunityService;
    if (service == null) return;
    unawaited(_runSave(() => write(service)));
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
    final ClubEvent? event = eventById(eventId);
    if (event == null) return;
    final bool going = !event.isGoing;
    _events = <ClubEvent>[
      for (final ClubEvent other in _events)
        if (other.id == eventId) other.copyWith(isGoing: going) else other,
    ];
    _saveLibrary(
      (UserService service, String uid) =>
          service.setGoing(uid, eventId, going),
    );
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
            (tag == null || post.tag == tag) &&
            canSeePost(post))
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

  bool isOwnPost(Post post) => post.authorId == currentUserId;

  /// Posts written by the current user, newest first.
  List<Post> get myPosts => postsBy(currentUserId);

  /// Posts written by [userId], newest first. Used on profiles. Another
  /// user's posts in a private community the current user is not in are
  /// left out; the user's own posts are always listed.
  List<Post> postsBy(String userId) {
    final List<Post> result = <Post>[
      for (final Post post in _posts)
        if (post.authorId == userId && (isOwnPost(post) || canSeePost(post)))
          post,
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
      id: isConnected ? _postService!.newPostId() : 'p_new_${_nextId++}',
      communityId: communityId,
      authorId: currentUserId,
      title: title.trim(),
      content: content.trim(),
      createdAt: DateTime.now(),
      imageUrl: imageUrl,
      tag: tag,
      poll: poll,
    );
    _posts = <Post>[post, ..._posts];
    if (isConnected) {
      _remotePostIds = <String>{..._remotePostIds, post.id};
      _save((PostService service) => service.savePost(post));
    }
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
    _saveRemotePost(postId);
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
    final int? choice = postById(postId)?.poll?.userChoice;
    if (_remotePostIds.contains(postId)) {
      final String userId = currentUserId;
      _save((PostService s) => s.votePoll(postId, userId, choice));
    }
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
    _saveRemotePost(postId);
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
    _saveRemotePost(postId);
    notifyListeners();
  }

  /// Reports another user's comment, like [reportPost]. The comment is
  /// hidden for the user who reported it.
  void reportComment(String commentId, {required String reason}) {
    final Comment? comment = commentById(commentId);
    if (comment == null || isOwnComment(comment) || comment.reportedByMe) {
      return;
    }
    _comments = <Comment>[
      for (final Comment c in _comments)
        if (c.id == commentId)
          c.copyWith(reportCount: c.reportCount + 1, reportedByMe: true)
        else
          c,
    ];
    if (_remoteCommentIds.contains(commentId)) {
      final String reporterId = currentUserId;
      _save(
        (PostService service) => service.reportComment(
          commentId: commentId,
          postId: comment.postId,
          authorId: comment.authorId,
          reporterId: reporterId,
          reason: reason,
        ),
      );
    }
    notifyListeners();
  }

  /// Whether the current user can remove [post] as an admin of its
  /// community (Remove post in the "⋯" menu, Reported content).
  bool canModerate(Post post) =>
      !isOwnPost(post) && (_isModerator || isAdminOf(post.communityId));

  /// Whether the current user can remove [comment] as an admin of the
  /// community of its post.
  bool canModerateComment(Comment comment) {
    final Post? post = postById(comment.postId);
    return !isOwnComment(comment) &&
        (_isModerator || (post != null && isAdminOf(post.communityId)));
  }

  // ---------------------------------------------------------- moderators

  /// Whether the user is an app moderator: they see every community,
  /// private ones too, and every report on the Moderation page, and can
  /// remove any post or comment, even one a community admin kept. Only
  /// the project owners make someone a moderator, in the Firebase console
  /// (`config/moderators`).
  bool get isModerator => _isModerator;

  /// The reported posts and comments for the Moderation page, most
  /// reported first.
  List<ReportedItem> get moderationQueue => ReportedItem.group(_reports);

  /// A moderator removes the reported post or comment and closes its
  /// reports.
  void moderatorRemove(ReportedItem item) {
    if (!_isModerator) return;
    final String? commentId = item.commentId;
    if (commentId != null) {
      deleteComment(commentId);
    } else {
      deletePost(item.postId);
    }
    _closeReports(item);
  }

  /// A moderator decides nothing is wrong: the reports are closed and the
  /// post or comment is shown to everyone again.
  void dismissReports(ReportedItem item) {
    if (!_isModerator) return;
    final String? commentId = item.commentId;
    if (commentId != null) {
      if (commentById(commentId) != null) keepReportedComment(commentId);
    } else if (postById(item.postId) != null) {
      keepReportedPost(item.postId);
    }
    _closeReports(item);
  }

  /// A moderator bans the author of a reported post or comment: the
  /// content is removed, the reports are closed and the author can no
  /// longer use the app.
  void banAuthor(ReportedItem item) {
    if (!_isModerator) return;
    setBanned(item.authorId, banned: true);
    moderatorRemove(item);
  }

  // ---------------------------------------------------------------- bans

  /// Whether an app moderator banned [userId].
  bool isBanned(String userId) => _bannedUserIds.contains(userId);

  /// The banned users, for the Admin panel.
  List<AppUser> get bannedUsers => <AppUser>[
    for (final String id in _bannedUserIds) userById(id),
  ];

  /// Every known user, by name, for the Users list of the Admin panel.
  List<AppUser> get allUsers {
    final Map<String, AppUser> byId = <String, AppUser>{
      for (final AppUser user in _allUsers) user.id: user,
      for (final String id in _bannedUserIds) id: userById(id),
    };
    return byId.values.toList()..sort(
      (AppUser a, AppUser b) =>
          a.username.toLowerCase().compareTo(b.username.toLowerCase()),
    );
  }

  /// Whether the current user may ban [userId]: a moderator, never
  /// themselves or the admin account.
  bool canBan(String userId) {
    if (!_isModerator || userId == currentUserId) return false;
    return !AppAdmin.isAdminEmail(userById(userId).email);
  }

  /// How many open reports are about content written by [userId].
  int reportsAgainst(String userId) => <String>{
    for (final ReportRecord report in _reports)
      if (report.authorId == userId) report.id,
  }.length;

  /// A moderator bans [userId], or lifts the ban. A banned user cannot log
  /// in, and their posts and comments are hidden from everyone.
  void setBanned(String userId, {required bool banned}) {
    if (!canBan(userId) || isBanned(userId) == banned) return;
    _bannedUserIds = banned
        ? <String>{..._bannedUserIds, userId}
        : <String>{
            for (final String id in _bannedUserIds)
              if (id != userId) id,
          };
    final UserService? service = _userService;
    if (service != null && isConnected) {
      final String byUid = currentUserId;
      unawaited(
        _runSave(() => service.setBanned(userId, banned, byUid: byUid)),
      );
    }
    notifyListeners();
  }

  /// A moderator deletes a community with all of its posts.
  void deleteCommunity(String communityId) {
    if (!_isModerator || communityById(communityId) == null) return;
    final Set<String> postIds = <String>{
      for (final Post post in _posts)
        if (post.communityId == communityId) post.id,
    };
    for (final String postId in postIds) {
      if (_remotePostIds.contains(postId)) {
        _save((PostService service) => service.deletePost(postId));
      }
    }
    _posts = <Post>[
      for (final Post post in _posts)
        if (post.communityId != communityId) post,
    ];
    _comments = <Comment>[
      for (final Comment comment in _comments)
        if (!postIds.contains(comment.postId)) comment,
    ];
    _communities = <Community>[
      for (final Community community in _communities)
        if (community.id != communityId) community,
    ];
    final CommunityService? service = _connectedCommunityService;
    if (service != null) {
      unawaited(_runSave(() => service.deleteCommunity(communityId)));
    }
    notifyListeners();
  }

  void _closeReports(ReportedItem item) {
    final Set<String> ids = <String>{
      for (final ReportRecord report in item.reports) report.id,
    };
    _reports = <ReportRecord>[
      for (final ReportRecord report in _reports)
        if (!ids.contains(report.id)) report,
    ];
    final PostService? service = _postService;
    if (service != null) {
      unawaited(_runSave(() => service.deleteReports(ids.toList())));
    }
    notifyListeners();
  }

  /// Reported posts and comments in [communityId], most reported first,
  /// for the admins' Reported content screen.
  ({List<Post> posts, List<Comment> comments}) reportedContentIn(
    String communityId,
  ) {
    final List<Post> posts = <Post>[
      for (final Post post in _posts)
        if (post.communityId == communityId && post.reportCount > 0) post,
    ]..sort((Post a, Post b) => b.reportCount.compareTo(a.reportCount));
    final List<Comment> comments = <Comment>[
      for (final Comment comment in _comments)
        if (comment.reportCount > 0 &&
            postById(comment.postId)?.communityId == communityId)
          comment,
    ]..sort((Comment a, Comment b) => b.reportCount.compareTo(a.reportCount));
    return (posts: posts, comments: comments);
  }

  /// An admin keeps a reported post: its reports are cleared and it is
  /// shown to everyone again.
  void keepReportedPost(String postId) {
    final Post? post = postById(postId);
    if (post == null || !(_isModerator || isAdminOf(post.communityId))) {
      return;
    }
    _posts = <Post>[
      for (final Post p in _posts)
        if (p.id == postId)
          p.copyWith(reportCount: 0, reportedByMe: false)
        else
          p,
    ];
    if (_remotePostIds.contains(postId)) {
      _save((PostService service) => service.clearPostReports(postId));
    }
    notifyListeners();
  }

  /// An admin keeps a reported comment.
  void keepReportedComment(String commentId) {
    final Comment? comment = commentById(commentId);
    if (comment == null || !canModerateComment(comment)) return;
    _comments = <Comment>[
      for (final Comment c in _comments)
        if (c.id == commentId)
          c.copyWith(reportCount: 0, reportedByMe: false)
        else
          c,
    ];
    if (_remoteCommentIds.contains(commentId)) {
      _save((PostService service) => service.clearCommentReports(commentId));
    }
    notifyListeners();
  }

  /// Whether the current user hid the post with "Hide post".
  bool isPostHidden(String postId) => _hiddenPostIds.contains(postId);

  /// Hides another user's post for the current user, like "Not interested"
  /// on Twitter, without reporting it. [hidden] false shows it again
  /// (Undo). Nobody else is told.
  void setPostHidden(String postId, {required bool hidden}) {
    final Post? post = postById(postId);
    if (post == null || isOwnPost(post) || isPostHidden(postId) == hidden) {
      return;
    }
    _hiddenPostIds = hidden
        ? <String>{..._hiddenPostIds, postId}
        : <String>{
            for (final String id in _hiddenPostIds)
              if (id != postId) id,
          };
    _saveLibrary(
      (UserService service, String uid) =>
          service.setPostHidden(uid, postId, hidden),
    );
    notifyListeners();
  }

  /// Whether the current user blocked [userId].
  bool isBlocked(String userId) => _blockedUserIds.contains(userId);

  /// The users the current user blocked, for Settings -> Blocked users.
  List<AppUser> get blockedUsers => <AppUser>[
    for (final String id in _blockedUserIds) userById(id),
  ];

  /// Blocks [userId], or unblocks them. A blocked user's posts, comments,
  /// notifications and chat are hidden, and the security rules stop them
  /// from sending the current user messages. The user's own account
  /// cannot be blocked.
  void setBlocked(String userId, {required bool blocked}) {
    if (userId == currentUserId || isBlocked(userId) == blocked) return;
    _blockedUserIds = blocked
        ? <String>{..._blockedUserIds, userId}
        : <String>{
            for (final String id in _blockedUserIds)
              if (id != userId) id,
          };
    _saveLibrary(
      (UserService service, String uid) =>
          service.setBlocked(uid, userId, blocked),
    );
    notifyListeners();
  }

  /// Karma of a user, like on Reddit: the upvotes minus the downvotes on
  /// all their posts and comments. The sample users also keep their
  /// starting karma.
  int karmaOf(String userId) {
    int karma = userById(userId).karma;
    for (final Post post in _posts) {
      if (post.authorId == userId) karma += post.score;
    }
    for (final Comment comment in _comments) {
      if (comment.authorId == userId) karma += comment.score;
    }
    return karma;
  }

  /// Posts the user has reported in this session.
  Set<String> get reportedPostIds => Set<String>.unmodifiable(_reportedPostIds);
  final Set<String> _reportedPostIds = <String>{};

  /// Whether reported content is hidden for the current user: right away
  /// for a user who reported it, and for everyone once
  /// [Post.hideAfterReports] users reported it. The admins of the
  /// community still see it, to decide in Reported content.
  bool _hiddenByReports({
    required bool reportedByMe,
    required bool hidden,
    required String communityId,
  }) {
    if (_isModerator || isAdminOf(communityId)) return false;
    return reportedByMe || hidden;
  }

  /// Reports another user's post with a [reason] (a `ReportReason` name).
  /// The report is saved in Firestore for the moderators and the post is
  /// hidden for the user who reported it.
  void reportPost(
    String postId, {
    required String reason,
    String details = '',
  }) {
    final Post? post = postById(postId);
    if (post == null || isOwnPost(post) || post.reportedByMe) return;
    _reportedPostIds.add(postId);
    _posts = <Post>[
      for (final Post p in _posts)
        if (p.id == postId)
          p.copyWith(reportCount: p.reportCount + 1, reportedByMe: true)
        else
          p,
    ];
    if (_remotePostIds.contains(postId)) {
      final String reporterId = currentUserId;
      _save(
        (PostService service) => service.reportPost(
          postId: postId,
          authorId: post.authorId,
          reporterId: reporterId,
          reason: reason,
          details: details,
        ),
      );
    }
    notifyListeners();
  }

  bool isSaved(String postId) => _savedPostIds.contains(postId);

  /// Saves the post for later, or takes it out of the saved list.
  void toggleSaved(String postId) {
    final bool save = !isSaved(postId);
    _savedPostIds = save
        ? <String>[postId, ..._savedPostIds]
        : <String>[
            for (final String id in _savedPostIds)
              if (id != postId) id,
          ];
    _saveLibrary(
      (UserService service, String uid) =>
          service.setPostSaved(uid, postId, save),
    );
    notifyListeners();
  }

  /// Posts the current user saved, most recently saved first.
  List<Post> get savedPosts {
    return <Post>[
      for (final String id in _savedPostIds)
        if (postById(id) case final Post post)
          if (canSeePost(post)) post,
    ];
  }

  /// Removes the post and all of its comments. Only its author or an
  /// admin of its community can.
  void deletePost(String postId) {
    final Post? target = postById(postId);
    if (target == null || !(isOwnPost(target) || canModerate(target))) {
      return;
    }
    if (_remotePostIds.contains(postId)) {
      _save((PostService service) => service.deletePost(postId));
    }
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
    final Post? voted = postById(postId);
    final int vote = voted?.userVote ?? 0;
    if (voted != null && _remotePostIds.contains(postId)) {
      final String userId = currentUserId;
      _save((PostService s) => s.votePost(postId, userId, vote));
      if (vote == 1) {
        _notify(
          voted.authorId,
          NotificationType.upvote,
          id: 'upvote_${postId}_$userId',
          postId: postId,
        );
      }
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ comments

  /// Comments of a post in display order: every top-level comment is
  /// followed by its replies, both oldest first.
  List<Comment> commentsForPost(String postId) {
    final List<Comment> all = <Comment>[
      for (final Comment comment in _comments)
        if (comment.postId == postId && _showComment(comment)) comment,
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
    return _comments
        .where((Comment c) => c.postId == postId && _showComment(c))
        .length;
  }

  /// Comments written by the current user, newest first.
  List<Comment> get myComments => commentsBy(currentUserId);

  /// Comments written by [userId], newest first. Used on profiles. Comments
  /// under posts the current user cannot see are left out.
  List<Comment> commentsBy(String userId) {
    return <Comment>[
      for (final Comment comment in _comments)
        if (comment.authorId == userId && _canSeeComment(comment)) comment,
    ]..sort((Comment a, Comment b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Whether a comment is shown under its post: not by a blocked user,
  /// and not hidden by reports (see [canSeePost]).
  bool _showComment(Comment comment) {
    if (isOwnComment(comment)) return true;
    if (isBlocked(comment.authorId)) return false;
    if (isBanned(comment.authorId) && !_isModerator) return false;
    final Post? post = postById(comment.postId);
    return !_hiddenByReports(
      reportedByMe: comment.reportedByMe,
      hidden: comment.isHiddenByReports,
      communityId: post?.communityId ?? '',
    );
  }

  bool _canSeeComment(Comment comment) {
    if (isOwnComment(comment)) return true;
    if (!_showComment(comment)) return false;
    final Post? post = postById(comment.postId);
    return post == null || canSeePost(post);
  }

  /// Adds a comment by the current user. When [replyTo] is given the new
  /// comment is shown as a reply. Replies stay one level deep, so replying
  /// to a reply attaches the comment to the same parent.
  void addComment({
    required String postId,
    required String content,
    Comment? replyTo,
  }) {
    // Comments on a Firestore post are saved there too.
    final bool remote = _remotePostIds.contains(postId);
    final Comment comment = Comment(
      id: remote ? _postService!.newCommentId() : 'cm_new_${_nextId++}',
      postId: postId,
      authorId: currentUserId,
      content: content.trim(),
      createdAt: DateTime.now(),
      parentId: replyTo == null ? null : (replyTo.parentId ?? replyTo.id),
    );
    _comments = <Comment>[..._comments, comment];
    if (remote) {
      _remoteCommentIds = <String>{..._remoteCommentIds, comment.id};
      _save((PostService service) => service.saveComment(comment));
      _notifyAboutComment(comment);
    }
    notifyListeners();
  }

  bool isOwnComment(Comment comment) => comment.authorId == currentUserId;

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
    final Comment? edited = commentById(commentId);
    if (edited != null && _remoteCommentIds.contains(commentId)) {
      _save((PostService service) => service.saveComment(edited));
    }
    notifyListeners();
  }

  /// Removes one of the current user's comments. Deleting a top-level
  /// comment also removes the replies under it.
  void deleteComment(String commentId) {
    final Comment? target = _comments
        .where((Comment c) => c.id == commentId)
        .firstOrNull;
    if (target == null ||
        !(isOwnComment(target) || canModerateComment(target))) {
      return;
    }
    final List<String> removedRemote = <String>[
      for (final Comment comment in _comments)
        if ((comment.id == commentId || comment.parentId == commentId) &&
            _remoteCommentIds.contains(comment.id))
          comment.id,
    ];
    if (removedRemote.isNotEmpty) {
      _save((PostService service) => service.deleteComments(removedRemote));
    }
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
    final int vote = commentById(commentId)?.userVote ?? 0;
    if (_remoteCommentIds.contains(commentId)) {
      final String userId = currentUserId;
      _save((PostService s) => s.voteComment(commentId, userId, vote));
    }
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
            !isBlocked(notification.actorId) &&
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
  /// back on shows them again. After login the choice is saved with the
  /// user, so it stays after a restart and no push is sent for that type.
  void setNotificationTypeEnabled(NotificationType type, bool enabled) {
    if (isNotificationTypeEnabled(type) == enabled) return;
    _mutedNotificationTypes = <NotificationType>{
      ..._mutedNotificationTypes.where((NotificationType t) => t != type),
      if (!enabled) type,
    };
    _saveLibrary(
      (UserService service, String uid) =>
          service.setNotificationTypeMuted(uid, type.name, !enabled),
    );
    notifyListeners();
  }

  void markAllNotificationsRead() {
    _setRead((AppNotification n) => !n.isRead);
  }

  void _setRead(bool Function(AppNotification) test) {
    if (!_notifications.any(test)) return;
    final List<String> remoteIds = <String>[
      for (final AppNotification notification in _notifications)
        if (test(notification) &&
            _remoteNotificationIds.contains(notification.id))
          notification.id,
    ];
    if (remoteIds.isNotEmpty) {
      _save((PostService s) => s.markNotificationsRead(remoteIds));
    }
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
        if (canSeePost(post) && (q.isEmpty || _postMatches(post, q))) post,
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

  // ------------------------------------------------------------ trending

  /// How long a post can count as trending.
  static const Duration trendingWindow = Duration(days: 7);

  /// How much attention a post got: its score plus two points for every
  /// comment, because a discussion says more than a quick vote.
  int engagement(Post post) => post.score + 2 * commentCount(post.id);

  /// Ranking for the Hot sort: [engagement] that loses weight as the post
  /// gets older, so a busy new post beats an old one with more votes
  /// (similar to Hacker News).
  double hotness(Post post, {DateTime? now}) {
    final double hours =
        (now ?? DateTime.now()).difference(post.createdAt).inMinutes / 60;
    final double age = hours < 0 ? 0 : hours;
    return engagement(post) / pow(age + 2, 1.5);
  }

  /// The posts people are talking about this week: posts from the last
  /// [trendingWindow] that the user can see, with some votes or comments,
  /// the most engaging first. At most [limit] posts.
  List<Post> trendingPosts({int limit = 5, DateTime? now}) {
    final DateTime since = (now ?? DateTime.now()).subtract(trendingWindow);
    final List<Post> result = <Post>[
      for (final Post post in _posts)
        if (canSeePost(post) &&
            post.createdAt.isAfter(since) &&
            engagement(post) > 0)
          post,
    ];
    result.sort((Post a, Post b) {
      final int byEngagement = engagement(b).compareTo(engagement(a));
      return byEngagement != 0
          ? byEngagement
          : b.createdAt.compareTo(a.createdAt);
    });
    return result.take(limit).toList();
  }

  void _sortPosts(List<Post> list, PostSort sort) {
    switch (sort) {
      case PostSort.newest:
        list.sort((Post a, Post b) => b.createdAt.compareTo(a.createdAt));
      case PostSort.hot:
        final DateTime now = DateTime.now();
        final Map<String, double> heat = <String, double>{
          for (final Post post in list) post.id: hotness(post, now: now),
        };
        list.sort((Post a, Post b) {
          final int byHeat = heat[b.id]!.compareTo(heat[a.id]!);
          return byHeat != 0 ? byHeat : b.createdAt.compareTo(a.createdAt);
        });
      case PostSort.voteCount:
        list.sort((Post a, Post b) {
          final int byScore = b.score.compareTo(a.score);
          return byScore != 0 ? byScore : b.createdAt.compareTo(a.createdAt);
        });
    }
  }
}
