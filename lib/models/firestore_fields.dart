/// Helpers for reading the maps that come from Firestore. A missing or
/// wrongly typed field gets a safe default instead of crashing the app.
///
/// Firestore Timestamps are turned into DateTime by the services before
/// the maps get here, so the models do not depend on Firestore.
library;

String readString(Object? value) => value is String ? value : '';

/// Accepts a DateTime, milliseconds or an ISO text.
DateTime readDate(Object? value) {
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}

/// Like [readDate], but null when the field is not set.
DateTime? readOptionalDate(Object? value) {
  return value == null ? null : readDate(value);
}

List<String> readStrings(Object? value) {
  if (value is! List) return const <String>[];
  return <String>[
    for (final Object? item in value)
      if (item is String) item,
  ];
}

/// Reads a map of user id -> number, like the `votes` of a post.
Map<String, int> readVotes(Object? value) {
  if (value is! Map) return const <String, int>{};
  final Map<String, int> votes = <String, int>{};
  value.forEach((Object? key, Object? vote) {
    if (key is String && vote is num) votes[key] = vote.toInt();
  });
  return votes;
}

/// Splits the votes of a post or comment into the current user's vote
/// (1, -1 or 0) and the sum of everyone else's votes.
({int others, int mine}) splitVotes(
  Map<String, int> votes,
  String? currentUserId,
) {
  int others = 0;
  int mine = 0;
  votes.forEach((String userId, int vote) {
    if (userId == currentUserId) {
      mine = vote.sign;
    } else {
      others += vote.sign;
    }
  });
  return (others: others, mine: mine);
}

/// The ids of the users who reported a post or comment: the keys of its
/// `reports` map (`reports.{userId}` = the reason).
Set<String> readReporters(Object? value) {
  if (value is! Map) return const <String>{};
  return <String>{
    for (final Object? key in value.keys)
      if (key is String) key,
  };
}
