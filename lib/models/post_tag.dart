/// Optional label the author puts on a post, like a flair on Reddit.
///
/// Some tags describe something that can be finished: a question gets an
/// answer, an item gets sold, a lost item is found. The author of such a
/// post can mark it solved, and the post then shows [solvedLabel].
enum PostTag {
  question('Question', 'Questions', solvedLabel: 'Solved'),
  discussion('Discussion', 'Discussions'),
  forSale('For sale', 'For sale', solvedLabel: 'Sold'),
  lostFound('Lost & found', 'Lost & found', solvedLabel: 'Found'),
  event('Event', 'Events');

  const PostTag(this.label, this.filterLabel, {this.solvedLabel});

  /// Text on the post, e.g. "Question".
  final String label;

  /// Text on the feed filter, e.g. "Questions".
  final String filterLabel;

  /// Badge text once the post is solved, or null if it cannot be solved.
  final String? solvedLabel;

  bool get canBeSolved => solvedLabel != null;
}
