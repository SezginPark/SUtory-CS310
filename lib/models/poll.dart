/// A poll attached to a post, e.g. "Should quiet hours start at 23:00?".
///
/// [votes] holds the votes of other users for every option (placeholder
/// data). The current user's choice is kept separately in [userChoice], so
/// it can be changed or taken back, the same way as post votes.
class Poll {
  const Poll({required this.options, required this.votes, this.userChoice});

  /// A new poll without any votes.
  factory Poll.create(List<String> options) {
    return Poll(
      options: <String>[for (final String option in options) option.trim()],
      votes: List<int>.filled(options.length, 0),
    );
  }

  /// A poll read from Firestore, where every user's choice is saved as
  /// user id -> option index. The choice of [currentUserId] becomes
  /// [userChoice]; the others are counted in [votes].
  factory Poll.fromChoices(
    List<String> options,
    Map<String, int> choices, {
    String? currentUserId,
  }) {
    final List<int> votes = List<int>.filled(options.length, 0);
    int? mine;
    choices.forEach((String userId, int index) {
      if (index < 0 || index >= options.length) return;
      if (userId == currentUserId) {
        mine = index;
      } else {
        votes[index]++;
      }
    });
    return Poll(options: options, votes: votes, userChoice: mine);
  }

  static const int minOptions = 2;
  static const int maxOptions = 5;

  final List<String> options;

  /// Votes from other users, one number per option.
  final List<int> votes;

  /// Index of the option the current user picked, or null.
  final int? userChoice;

  bool get hasVoted => userChoice != null;

  int votesFor(int index) => votes[index] + (userChoice == index ? 1 : 0);

  int get totalVotes {
    final int others = votes.fold<int>(0, (int sum, int v) => sum + v);
    return others + (hasVoted ? 1 : 0);
  }

  /// Share of all votes that went to option [index], from 0 to 1.
  double shareOf(int index) {
    return totalVotes == 0 ? 0 : votesFor(index) / totalVotes;
  }

  /// The poll after the user tapped option [index]: the vote goes to that
  /// option, or is taken back when the option was already chosen.
  Poll choose(int index) {
    return Poll(
      options: options,
      votes: votes,
      userChoice: userChoice == index ? null : index,
    );
  }
}
