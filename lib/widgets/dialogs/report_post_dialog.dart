import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../state/app_state_scope.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_spacing.dart';
import '../app_buttons.dart';

/// Reasons a user can pick when reporting a post.
enum ReportReason {
  spam('Spam'),
  harassment('Harassment'),
  inappropriate('Inappropriate content'),
  other('Other');

  const ReportReason(this.label);
  final String label;
}

/// What the user chose in [ReportPostDialog].
typedef PostReport = ({ReportReason reason, String details});

/// Dialog for reporting another user's post. The user must pick a reason;
/// picking "Other" reveals a text box for an optional description.
///
/// Pops with the chosen [PostReport], or with null when cancelled.
class ReportPostDialog extends StatefulWidget {
  const ReportPostDialog({super.key, this.what = 'post'});

  /// What is reported, for the title: "post" or "comment".
  final String what;

  @override
  State<ReportPostDialog> createState() => _ReportPostDialogState();
}

class _ReportPostDialogState extends State<ReportPostDialog> {
  final TextEditingController _detailsController = TextEditingController();
  ReportReason? _reason;
  bool _showError = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_reason == null) {
      setState(() => _showError = true);
      return;
    }
    final PostReport report = (
      reason: _reason!,
      details: _reason == ReportReason.other
          ? _detailsController.text.trim()
          : '',
    );
    Navigator.of(context).pop(report);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('Report ${widget.what}'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Why are you reporting this?'),
            const SizedBox(height: AppSpacing.sm),
            for (final ReportReason reason in ReportReason.values)
              _ReasonOption(
                label: reason.label,
                isSelected: _reason == reason,
                onTap: () => setState(() {
                  _reason = reason;
                  _showError = false;
                }),
              ),
            if (_reason == ReportReason.other) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _detailsController,
                minLines: 2,
                maxLines: 4,
                style: context.text.body,
                decoration: const InputDecoration(
                  hintText: 'Please describe the problem... (optional)',
                ),
              ),
            ],
            if (_showError) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text('Please select a reason', style: context.text.error),
            ],
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: <Widget>[
        SecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillFilledButton(label: 'Report', onPressed: _submit),
      ],
    );
  }
}

/// One selectable row with a radio-style icon.
class _ReasonOption extends StatelessWidget {
  const _ReasonOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: context.palette.textPrimary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: context.text.body.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the report dialog for [postId]. The report is saved for the
/// moderators (`reports` in Firestore).
Future<void> showReportDialog(BuildContext context, String postId) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final AppState state = AppStateScope.read(context);

  final PostReport? report = await showDialog<PostReport>(
    context: context,
    builder: (BuildContext dialogContext) => const ReportPostDialog(),
  );
  if (report == null) return;
  final ReportReason reason = report.reason;
  state.reportPost(postId, reason: reason.name, details: report.details);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'Report submitted (${reason.label}). Thank you! '
          'The moderators will look at it.',
        ),
      ),
    );
}

/// Opens the report dialog for a comment. The report is saved for the
/// moderators and the comment is hidden for the user who reported it.
Future<void> showReportCommentDialog(
  BuildContext context,
  String commentId,
) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final AppState state = AppStateScope.read(context);

  final PostReport? report = await showDialog<PostReport>(
    context: context,
    builder: (BuildContext dialogContext) =>
        const ReportPostDialog(what: 'comment'),
  );
  if (report == null) return;
  state.reportComment(commentId, reason: report.reason.name);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'Report submitted (${report.reason.label}). Thank you! '
          'The comment is hidden for you.',
        ),
      ),
    );
}
