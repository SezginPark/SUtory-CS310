import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/account_type.dart';
import '../services/auth_service.dart';
import '../state/auth_controller.dart';
import '../theme/app_spacing.dart';
import '../utils/validators.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/auth_switch_text.dart';
import '../widgets/dialogs/confirmation_dialog.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 2 - Sign Up. A form with four fields and inline validation.
/// A valid submission creates the account in Firebase Authentication,
/// saves the profile in Firestore and sends a verification email. After
/// the confirmation dialog the user lands on the verification screen.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _busy = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final NavigatorState navigator = Navigator.of(context);
    final String username = _usernameController.text.trim();
    final String email = _emailController.text.trim().toLowerCase();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      await context.read<AuthController>().signUp(
        username: username,
        email: email,
        password: _passwordController.text,
      );
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorMessage = error.message;
        });
      }
      return;
    }
    if (!mounted) return;

    final bool isAlumni = AccountType.fromEmail(email) == AccountType.alumni;
    await showConfirmationDialog(
      context,
      title: 'Account created',
      message:
          'Welcome${isAlumni ? ' back to campus' : ' to SUtory'}, '
          '@$username! We sent a verification link to $email.'
          '${isAlumni ? ' Your posts will show an Alumni badge.' : ''}',
      buttonLabel: 'Continue',
    );

    // Back to the first screen, which now shows the verification screen.
    navigator.popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No title or line in the app bar: the heading below is the title.
      appBar: AppBar(shape: const Border()),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: ResponsiveCenter(
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Create Account', style: context.text.display),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Students join with ${Validators.universityDomain}, '
                    'graduates with ${Validators.alumniDomain}.',
                    style: context.text.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  LabeledTextField(
                    label: 'Username',
                    controller: _usernameController,
                    textInputAction: TextInputAction.next,
                    validator: Validators.username,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'University email',
                    controller: _emailController,
                    hintText: 'name${Validators.universityDomain}',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.universityEmail,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Password',
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    validator: Validators.password,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Confirm password',
                    controller: _confirmController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: (String? value) {
                      return Validators.confirmPassword(
                        value,
                        _passwordController.text,
                      );
                    },
                    onFieldSubmitted: (String value) => _signUp(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (_errorMessage != null) ...<Widget>[
                    Text(
                      _errorMessage!,
                      style: context.text.error,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  PrimaryButton(
                    label: _busy ? 'Creating account...' : 'Sign Up',
                    onPressed: _busy ? null : _signUp,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const AuthSwitchText(
                      question: 'Already have an account?',
                      action: 'Log in',
                    ),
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
