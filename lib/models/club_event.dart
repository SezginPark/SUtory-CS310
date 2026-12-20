import 'firestore_fields.dart';

/// An event of an official club, such as a workshop or a screening.
class ClubEvent {
  const ClubEvent({
    required this.id,
    required this.communityId,
    required this.title,
    required this.place,
    required this.startsAt,
    this.goingCount = 0,
    this.isGoing = false,
  });

  final String id;
  final String communityId;
  final String title;

  /// Where it happens, e.g. "FENS L062".
  final String place;
  final DateTime startsAt;

  /// Other people who said they are going.
  final int goingCount;

  /// Whether the current user tapped "I'm going".
  final bool isGoing;

  /// Number shown on the card, including the current user.
  int get going => goingCount + (isGoing ? 1 : 0);

  /// The event as a map for Firestore (`events/{id}`). The id is the
  /// document id. Who is going is saved as a list of user ids
  /// (`goingIds`), which [fromMap] turns into [goingCount] and [isGoing].
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'communityId': communityId,
      'title': title,
      'place': place,
      'startsAt': startsAt,
    };
  }

  /// Builds an event from a Firestore map, as seen by [currentUserId].
  /// Missing or wrongly typed fields get safe defaults.
  factory ClubEvent.fromMap(
    String id,
    Map<String, dynamic>? map, {
    String? currentUserId,
  }) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final List<String> going = readStrings(data['goingIds']);
    return ClubEvent(
      id: id,
      communityId: readString(data['communityId']),
      title: readString(data['title']),
      place: readString(data['place']),
      startsAt: readDate(data['startsAt']),
      goingCount: going.where((String uid) => uid != currentUserId).length,
      isGoing: currentUserId != null && going.contains(currentUserId),
    );
  }

  ClubEvent copyWith({bool? isGoing}) {
    return ClubEvent(
      id: id,
      communityId: communityId,
      title: title,
      place: place,
      startsAt: startsAt,
      goingCount: goingCount,
      isGoing: isGoing ?? this.isGoing,
    );
  }
}
