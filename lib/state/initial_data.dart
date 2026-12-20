import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/club_event.dart';
import '../models/comment.dart';
import '../models/community.dart';
import '../models/post.dart';

/// What [AppState] holds before any data arrives from Firestore.
///
/// The app starts empty: everything it shows comes from the database after
/// login. Tests, which run without Firebase, pass their own data here (see
/// test/fakes/sample_data.dart).
class InitialData {
  const InitialData({
    this.currentUserId = 'me',
    this.users = const <AppUser>[],
    this.communities = const <Community>[],
    this.posts = const <Post>[],
    this.comments = const <Comment>[],
    this.events = const <ClubEvent>[],
    this.notifications = const <AppNotification>[],
  });

  /// Id of the current user until a real user logs in.
  final String currentUserId;
  final List<AppUser> users;
  final List<Community> communities;
  final List<Post> posts;
  final List<Comment> comments;
  final List<ClubEvent> events;
  final List<AppNotification> notifications;
}
