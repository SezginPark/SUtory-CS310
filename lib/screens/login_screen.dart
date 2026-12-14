import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_logo.dart';
import '../widgets/auth_switch_text.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 1 - Login. UI only in Step 2.2: a valid form simply opens the
/// Home Feed, real authentication comes in Step 3.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _logIn() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    AppStateScope.read(context)
      ..signIn(email: _emailController.text.trim().toLowerCase())
      ..selectTab(0);
    Navigator.of(context).pushReplacementNamed(AppRoutes.main);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.xl,
            ),
            child: ResponsiveCenter(
              child: Form(
                key: _formKey,
                autovalidateMode: _autovalidateMode,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Center(child: AppLogo(size: 72)),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Welcome back',
                      style: context.text.display,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'The campus forum for Sabancı students',
                      style: context.text.bodyMuted,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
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
                      textInputAction: TextInputAction.done,
                      validator: (String? value) {
                        return Validators.requiredField(value, 'Password');
                      },
                      onFieldSubmitted: (String value) => _logIn(),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(label: 'Log In', onPressed: _logIn),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(AppRoutes.signUp);
                      },
                      child: const AuthSwitchText(
                        question: "Don't have an account?",
                        action: 'Sign up',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
