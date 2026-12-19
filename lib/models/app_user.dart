import 'account_type.dart';

/// A SUtory user.
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.email,
    required this.joinedAt,
    this.karma = 0,
    this.bio = '',
    this.photo = '',
  });

  final String id;
  final String username;
  final String email;
  final DateTime joinedAt;

  /// Score collected from votes on the user's posts and comments.
  final int karma;

  /// A few words the user wrote about themselves, shown on their profile.
  final String bio;

  /// Profile photo as a data link (see `ImageData`), or empty for the
  /// letter avatar.
  final String photo;

  /// Longest bio that can be saved.
  static const int maxBioLength = 160;

  /// Username the way it is shown in the UI, e.g. "@night_owl".
  String get handle => '@$username';

  /// Student or alumni, read from the email domain.
  AccountType get accountType {
    return AccountType.fromEmail(email) ?? AccountType.student;
  }

  bool get isAlumni => accountType == AccountType.alumni;

  /// The user as a map for Firestore (`users/{id}`). The id is the
  /// document id, so it is not stored inside the map. The bio and photo
  /// are left out: they are only changed from Edit profile (see
  /// `UserService.saveProfileDetails`), so saving the user at login never
  /// clears them.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'username': username,
      'email': email,
      'joinedAt': joinedAt,
      'karma': karma,
    };
  }

  /// Builds a user from a Firestore map. Missing or wrongly typed fields
  /// get a safe default instead of crashing the app.
  factory AppUser.fromMap(String id, Map<String, dynamic>? map) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final Object? username = data['username'];
    final Object? email = data['email'];
    final Object? karma = data['karma'];
    final Object? bio = data['bio'];
    final Object? photo = data['photo'];
    return AppUser(
      id: id,
      username: username is String && username.isNotEmpty ? username : 'user',
      email: email is String ? email : '',
      joinedAt: _readDate(data['joinedAt']),
      karma: karma is num ? karma.toInt() : 0,
      bio: bio is String ? bio : '',
      photo: photo is String ? photo : '',
    );
  }

  /// Accepts a DateTime, milliseconds or an ISO text. Firestore Timestamps
  /// are turned into DateTime by the service before they get here.
  static DateTime _readDate(Object? value) {
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  AppUser copyWith({
    String? username,
    String? email,
    int? karma,
    String? bio,
    String? photo,
  }) {
    return AppUser(
      id: id,
      username: username ?? this.username,
      email: email ?? this.email,
      joinedAt: joinedAt,
      karma: karma ?? this.karma,
      bio: bio ?? this.bio,
      photo: photo ?? this.photo,
    );
  }
}
