/// A topic board such as su/Courses.
class Community {
  const Community({
    required this.id,
    required this.name,
    required this.description,
    required this.memberCount,
    this.isJoined = false,
    this.isOfficial = false,
    this.adminIds = const <String>[],
    this.isPrivate = false,
    this.isRequested = false,
    this.memberIds = const <String>[],
    this.requestIds = const <String>[],
  });

  final String id;

  /// Name without the prefix, e.g. "Courses".
  final String name;
  final String description;
  final int memberCount;

  /// Whether the current user has joined this community.
  final bool isJoined;

  /// Official student clubs get a verified check next to their name. Only
  /// the app admins can set this, users cannot turn it on themselves.
  final bool isOfficial;

  /// Users who run the community. They can pin posts, create events and,
  /// in a private community, accept new members.
  final List<String> adminIds;

  /// Private communities show their posts only to members. Joining sends a
  /// request that an admin has to accept.
  final bool isPrivate;

  /// Whether the current user asked to join this private community and is
  /// waiting for an admin.
  final bool isRequested;

  /// Other users known to be members, shown on the Members page. The
  /// current user's own membership is [isJoined].
  final List<String> memberIds;

  /// Users waiting for an admin to accept them.
  final List<String> requestIds;

  bool isAdmin(String userId) => adminIds.contains(userId);

  /// Whether the current user can read the posts.
  bool get canSeePosts => !isPrivate || isJoined;

  /// Name the way it is shown in the UI, e.g. "su/Courses".
  String get displayName => 'su/$name';

  Community copyWith({
    int? memberCount,
    bool? isJoined,
    List<String>? adminIds,
    bool? isRequested,
    List<String>? memberIds,
    List<String>? requestIds,
  }) {
    return Community(
      id: id,
      name: name,
      description: description,
      memberCount: memberCount ?? this.memberCount,
      isJoined: isJoined ?? this.isJoined,
      isOfficial: isOfficial,
      adminIds: adminIds ?? this.adminIds,
      isPrivate: isPrivate,
      isRequested: isRequested ?? this.isRequested,
      memberIds: memberIds ?? this.memberIds,
      requestIds: requestIds ?? this.requestIds,
    );
  }
}
