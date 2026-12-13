import 'package:flutter/material.dart';

import '../../models/comment.dart';
import '../../state/app_state.dart';
import '../../state/app_state_scope.dart';
import '../app_buttons.dart';

/// Asks the user to confirm deleting one of their own comments or replies.
class DeleteCommentDialog extends StatelessWidget {
  const DeleteCommentDialog({super.key, required this.isReply});

  /// Replies have no replies of their own, so the message is shorter.
  final bool isReply;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        isReply ? 'Delete reply?' : 'Delete comment?',
        textAlign: TextAlign.center,
      ),
      content: Text(
        isReply
            ? "This reply will be removed. This can't be undone."
            : 'This comment and its replies will be removed. '
                  "This can't be undone.",
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: <Widget>[
        SecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        PillFilledButton(
          label: 'Delete',
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

/// Opens the delete dialog and, if the user confirms, removes [comment]
/// from the shared state and shows a confirmation message.
///
/// Returns true when the comment was deleted.
Future<bool> confirmAndDeleteComment(
  BuildContext context,
  Comment comment,
) async {
  final AppState state = AppStateScope.read(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

  final bool confirmed =
      await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) =>
            DeleteCommentDialog(isReply: comment.isReply),
      ) ??
      false;
  if (!confirmed) return false;

  state.deleteComment(comment.id);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(comment.isReply ? 'Reply deleted' : 'Comment deleted'),
      ),
    );
  return true;
}
