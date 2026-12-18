import 'package:flutter/material.dart';

import '../../state/app_state_scope.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../utils/share_links.dart';
import '../app_buttons.dart';

/// Dialog where the user pastes an invite link a friend sent them.
///
/// Pops with the id of the community the link points to, or with null when
/// cancelled. A wrong link shows an error under the text box instead.
class JoinWithLinkDialog extends StatefulWidget {
  const JoinWithLinkDialog({super.key});

  @override
  State<JoinWithLinkDialog> createState() => _JoinWithLinkDialogState();
}

class _JoinWithLinkDialogState extends State<JoinWithLinkDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _check(String text) {
    if (text.trim().isEmpty) return 'Paste the link first';
    final String? id = ShareLinks.communityIdFromInvite(text);
    if (id == null) return 'This is not a SUtory invite link';
    if (AppStateScope.read(context).communityById(id) == null) {
      return 'This community does not exist anymore';
    }
    return null;
  }

  void _submit() {
    final String? error = _check(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(
      context,
    ).pop(ShareLinks.communityIdFromInvite(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Join with a link'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Paste the invite link a friend sent you.'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              style: context.text.body,
              decoration: InputDecoration(
                hintText: 'sutory.app/join/…',
                prefixIcon: const Icon(Icons.link_rounded),
                errorText: _error,
                errorMaxLines: 2,
              ),
              onChanged: (String value) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (String value) => _submit(),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: <Widget>[
        SecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillFilledButton(label: 'Join', onPressed: _submit),
      ],
    );
  }
}
