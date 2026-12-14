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

  /// Users who run the community. They can pin posts and create events.
  final List<String> adminIds;

  bool isAdmin(String userId) => adminIds.contains(userId);

  /// Name the way it is shown in the UI, e.g. "su/Courses".
  String get displayName => 'su/$name';

  Community copyWith({int? memberCount, bool? isJoined}) {
    return Community(
      id: id,
      name: name,
      description: description,
      memberCount: memberCount ?? this.memberCount,
      isJoined: isJoined ?? this.isJoined,
      isOfficial: isOfficial,
      adminIds: adminIds,
    );
  }
}
