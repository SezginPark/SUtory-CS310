import 'account_type.dart';

/// A SUtory user.
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.email,
    required this.joinedAt,
    this.karma = 0,
  });

  final String id;
  final String username;
  final String email;
  final DateTime joinedAt;

  /// Score collected from votes on the user's posts and comments.
  final int karma;

  /// Username the way it is shown in the UI, e.g. "@night_owl".
  String get handle => '@$username';

  /// Student or alumni, read from the email domain.
  AccountType get accountType {
    return AccountType.fromEmail(email) ?? AccountType.student;
  }

  bool get isAlumni => accountType == AccountType.alumni;

  /// The user as a map for Firestore (`users/{id}`). The id is the
  /// document id, so it is not stored inside the map.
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
    return AppUser(
      id: id,
      username: username is String && username.isNotEmpty ? username : 'user',
      email: email is String ? email : '',
      joinedAt: _readDate(data['joinedAt']),
      karma: karma is num ? karma.toInt() : 0,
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

  AppUser copyWith({String? username, String? email, int? karma}) {
    return AppUser(
      id: id,
      username: username ?? this.username,
      email: email ?? this.email,
      joinedAt: joinedAt,
      karma: karma ?? this.karma,
    );
  }
}
