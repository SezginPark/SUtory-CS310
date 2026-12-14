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

  /// Other people who said they are going (placeholder data).
  final int goingCount;

  /// Whether the current user tapped "I'm going".
  final bool isGoing;

  /// Number shown on the card, including the current user.
  int get going => goingCount + (isGoing ? 1 : 0);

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
