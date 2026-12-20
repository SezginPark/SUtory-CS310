import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../state/auth_controller.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';

/// Login screen -> "Forgot password?". The user enters their university
/// email and Firebase sends a link to choose a new password.
///
/// Pops with the email the link was sent to, or null when cancelled.
class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key, this.initialEmail = ''});

  /// Filled in from the login form, so the user does not type it again.
  final String initialEmail;

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail.trim(),
  );
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    final NavigatorState navigator = Navigator.of(context);
    final String email = _email.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await context.read<AuthController>().sendPasswordReset(email);
      navigator.pop(email);
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Reset your password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Enter your university email. We will send you a link to '
              'choose a new password.',
              style: context.text.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const ValueKey<String>('reset-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofocus: widget.initialEmail.isEmpty,
              validator: Validators.universityEmail,
              onFieldSubmitted: (String _) => _send(),
              decoration: InputDecoration(
                hintText: 'name${Validators.universityDomain}',
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(_error!, style: context.text.error),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Sending...' : 'Send link'),
        ),
      ],
    );
  }
}

/// Opens [ForgotPasswordDialog] and, after the link is sent, tells the user
/// to check their inbox.
Future<void> showForgotPasswordDialog(
  BuildContext context, {
  String initialEmail = '',
}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String? email = await showDialog<String>(
    context: context,
    builder: (BuildContext context) =>
        ForgotPasswordDialog(initialEmail: initialEmail),
  );
  if (email == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'If an account exists for $email, a link to reset your password '
          'is on its way. Check your inbox and spam folder.',
        ),
      ),
    );
}
