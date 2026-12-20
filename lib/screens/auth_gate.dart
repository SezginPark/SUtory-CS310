import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../state/app_state_scope.dart';
import '../state/auth_controller.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/responsive_center.dart';
import 'banned_screen.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

/// First screen of the app. It decides what to show from the login state:
/// Login when nobody is signed in, the verification screen when the email
/// is not verified yet, and the main app once the user is signed in.
///
/// Firebase remembers the signed-in user, so someone who reopens the app
/// goes straight to the main app.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _openedMain = false;

  /// Opens the main app once, after this frame is drawn.
  void _openMain(AppUser profile) {
    if (_openedMain) return;
    _openedMain = true;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      // Start loading the posts from Firestore as this user.
      AppStateScope.read(context)
        ..connectUser(profile)
        ..updateProfile(username: profile.username, email: profile.email)
        ..selectTab(0);
      Navigator.of(context).pushReplacementNamed(AppRoutes.main);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    // Only act while this screen is on top (not under Sign Up).
    final bool isCurrent = ModalRoute.of(context)?.isCurrent ?? true;

    switch (auth.status) {
      case AuthStatus.signedOut:
        _openedMain = false;
        return const LoginScreen();
      case AuthStatus.needsVerification:
        return const VerifyEmailScreen();
      case AuthStatus.banned:
        _openedMain = false;
        return BannedScreen(onLogOut: auth.signOut);
      case AuthStatus.error:
        return _ProfileError(
          message: auth.errorMessage ?? 'Something went wrong.',
          onRetry: auth.retry,
          onLogOut: auth.signOut,
        );
      case AuthStatus.signedIn:
        final AppUser? profile = auth.profile;
        if (profile != null && isCurrent) _openMain(profile);
        return const _Loading();
      case AuthStatus.loading:
        return const _Loading();
    }
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

/// Shown when the user is signed in but the profile could not be loaded.
class _ProfileError extends StatelessWidget {
  const _ProfileError({
    required this.message,
    required this.onRetry,
    required this.onLogOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.screen,
            child: ResponsiveCenter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: context.palette.textSecondary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    style: context.text.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(label: 'Try again', onPressed: onRetry),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(onPressed: onLogOut, child: const Text('Log out')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
