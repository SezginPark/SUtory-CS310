import 'firestore_fields.dart';

/// One report in `reports/{postId or commentId}_{reporterId}`: who reported
/// what and why. Only the app moderators can read these (see
/// firestore.rules), on the Moderation page.
class ReportRecord {
  const ReportRecord({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.reporterId,
    required this.reason,
    this.commentId,
    this.details = '',
    this.createdAt,
  });

  final String id;

  /// The reported post, or the post of the reported comment.
  final String postId;

  /// Set when a comment was reported.
  final String? commentId;

  /// The user who wrote the reported post or comment.
  final String authorId;
  final String reporterId;

  /// A `ReportReason` name, like `harassment`.
  final String reason;
  final String details;
  final DateTime? createdAt;

  bool get isAboutComment => commentId != null;

  /// What was reported: the comment id for a comment, else the post id.
  String get targetId => commentId ?? postId;

  factory ReportRecord.fromMap(String id, Map<String, dynamic> data) {
    final String commentId = readString(data['commentId']);
    return ReportRecord(
      id: id,
      postId: readString(data['postId']),
      commentId: commentId.isEmpty ? null : commentId,
      authorId: readString(data['authorId']),
      reporterId: readString(data['reporterId']),
      reason: readString(data['reason']),
      details: readString(data['details']),
      createdAt: readOptionalDate(data['createdAt']),
    );
  }
}

/// The reports about one post or comment, grouped for the Moderation page.
class ReportedItem {
  const ReportedItem(this.reports);

  /// At least one; all about the same post or comment.
  final List<ReportRecord> reports;

  ReportRecord get first => reports.first;
  String get targetId => first.targetId;
  String get postId => first.postId;
  String? get commentId => first.commentId;
  bool get isAboutComment => first.isAboutComment;
  String get authorId => first.authorId;

  /// How many users reported it.
  int get count => reports.length;

  /// The reasons given, most common first, without repeats.
  List<String> get reasons {
    final Map<String, int> counts = <String, int>{};
    for (final ReportRecord report in reports) {
      counts[report.reason] = (counts[report.reason] ?? 0) + 1;
    }
    return counts.keys.toList()
      ..sort((String a, String b) => counts[b]!.compareTo(counts[a]!));
  }

  /// The reports grouped by what they are about, most reported first.
  static List<ReportedItem> group(Iterable<ReportRecord> reports) {
    final Map<String, List<ReportRecord>> byTarget =
        <String, List<ReportRecord>>{};
    for (final ReportRecord report in reports) {
      byTarget.putIfAbsent(report.targetId, () => <ReportRecord>[]).add(report);
    }
    return <ReportedItem>[
      for (final List<ReportRecord> list in byTarget.values) ReportedItem(list),
    ]..sort((ReportedItem a, ReportedItem b) => b.count.compareTo(a.count));
  }
}
