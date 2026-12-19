import 'firestore_fields.dart';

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

  /// The community as a map for Firestore (`communities/{id}`). The id is
  /// the document id.
  ///
  /// In Firestore `memberIds` holds every member, the current user
  /// included, and `requestIds` everyone waiting to join. [fromMap] turns
  /// that back into [isJoined] and [isRequested] for the user who reads it.
  /// [isJoined] and [isRequested] are not stored by this method, because
  /// they belong to one user; pass [userId] to add that user to the lists.
  Map<String, dynamic> toMap({String? userId}) {
    return <String, dynamic>{
      'name': name,
      'description': description,
      'memberCount': memberCount,
      'isOfficial': isOfficial,
      'isPrivate': isPrivate,
      'adminIds': adminIds,
      'memberIds': <String>[
        ...memberIds,
        if (userId != null && isJoined && !memberIds.contains(userId)) userId,
      ],
      'requestIds': <String>[
        ...requestIds,
        if (userId != null && isRequested && !requestIds.contains(userId))
          userId,
      ],
    };
  }

  /// Builds a community from a Firestore map, as seen by [currentUserId].
  /// Missing or wrongly typed fields get safe defaults instead of crashing
  /// the app.
  factory Community.fromMap(
    String id,
    Map<String, dynamic>? map, {
    String? currentUserId,
  }) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final Object? count = data['memberCount'];
    final String name = readString(data['name']);
    final List<String> members = readStrings(data['memberIds']);
    final List<String> requests = readStrings(data['requestIds']);
    return Community(
      id: id,
      name: name.isEmpty ? id : name,
      description: readString(data['description']),
      memberCount: count is num && count > 0 ? count.toInt() : 0,
      isJoined: currentUserId != null && members.contains(currentUserId),
      isOfficial: data['isOfficial'] == true,
      adminIds: readStrings(data['adminIds']),
      isPrivate: data['isPrivate'] == true,
      isRequested: currentUserId != null && requests.contains(currentUserId),
      memberIds: <String>[
        for (final String member in members)
          if (member != currentUserId) member,
      ],
      requestIds: <String>[
        for (final String request in requests)
          if (request != currentUserId) request,
      ],
    );
  }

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
