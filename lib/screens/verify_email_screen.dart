import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../state/auth_controller.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/responsive_center.dart';

/// Shown after Sign Up (or Login) while the email address is not verified.
/// The user opens the link in the email, then taps the button here.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on AuthException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _check() async {
    final AuthController auth = context.read<AuthController>();
    final bool verified = await auth.checkEmailVerified();
    if (!verified) {
      _showMessage(
        'Not verified yet. Open the link in the email, then try again.',
      );
    }
  }

  Future<void> _resend() async {
    await context.read<AuthController>().resendVerificationEmail();
    _showMessage('Verification email sent again.');
  }

  @override
  Widget build(BuildContext context) {
    final String email =
        context.watch<AuthController>().account?.email ?? 'your email';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ResponsiveCenter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: 56,
                    color: context.palette.accent,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Verify your email',
                    style: context.text.display,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'We sent a link to $email. Open it to activate your '
                    'account, then come back here. If you cannot find it, '
                    'check your spam folder.',
                    style: context.text.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: "I've verified my email",
                    onPressed: _busy ? null : () => _run(_check),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _busy ? null : () => _run(_resend),
                    child: const Text('Send the email again'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(context.read<AuthController>().signOut),
                    child: const Text('Use a different account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
