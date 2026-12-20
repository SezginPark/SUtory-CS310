import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../state/auth_controller.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/responsive_center.dart';

/// Shown after Sign Up (or Login) while the email address is not verified.
/// The user opens the link in the email. The screen notices it by itself:
/// it checks again every few seconds and whenever the user comes back to
/// the app, and then opens the app. The button checks right away.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  /// How often the screen checks whether the email was verified.
  static const Duration checkEvery = Duration(seconds: 5);

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  bool _busy = false;
  bool _checking = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(
      VerifyEmailScreen.checkEvery,
      (Timer _) => _checkQuietly(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user is back from the email app or the browser.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkQuietly();
  }

  /// Checks without showing anything; the app opens when it worked.
  Future<void> _checkQuietly() async {
    if (_busy || _checking || !mounted) return;
    _checking = true;
    try {
      final AuthController auth = context.read<AuthController>();
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      if (await auth.checkEmailVerified()) _welcome(messenger);
    } on AuthException {
      // No connection right now; the next check tries again.
    } finally {
      _checking = false;
    }
  }

  void _welcome(ScaffoldMessengerState messenger) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Email verified. Welcome to SUtory!')),
      );
  }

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
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool verified = await auth.checkEmailVerified();
    if (verified) {
      _welcome(messenger);
    } else {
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
                    'account. This screen moves on by itself once it is '
                    'done.',
                    style: context.text.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Step(
                    number: 1,
                    text: 'Open the email from SUtory. If it is not in your '
                        'inbox, check the spam folder.',
                  ),
                  const _Step(number: 2, text: 'Tap the link in the email.'),
                  const _Step(
                    number: 3,
                    text: 'Come back here. You will be logged in '
                        'automatically.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: context.palette.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Waiting for verification...',
                          style: context.text.meta,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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

/// One numbered step of the instructions.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 12,
            backgroundColor: p.accentSoft,
            child: Text(
              '$number',
              style: context.text.meta.copyWith(
                color: p.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: context.text.body)),
        ],
      ),
    );
  }
}
