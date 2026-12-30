import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/validators/form_validators.dart';
import '../providers/auth_form_providers.dart';
import '../providers/auth_ui_state_providers.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_error_banner.dart';

/// Firebase email/password login screen.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final obscurePassword = ref.watch(loginObscurePasswordProvider);
    final submitting = ref.watch(authSubmittingProvider);
    final errorMessage = ref.watch(authErrorMessageProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.local_cafe,
                            size: 30,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Cafeteria App',
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('login_email_field'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'customer@cafeteria.local',
                        prefixIcon: Icon(Icons.email_outlined),
                        isDense: true,
                      ),
                      validator: FormValidators.email,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const ValueKey('login_password_field'),
                      controller: _passwordController,
                      obscureText: obscurePassword,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        isDense: true,
                        suffixIcon: IconButton(
                          onPressed: () => ref
                              .read(loginObscurePasswordProvider.notifier)
                              .toggle(),
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          tooltip: obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                        ),
                      ),
                      validator: FormValidators.password,
                      onFieldSubmitted: (_) => _submitForm(),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('login_submit_button'),
                      onPressed: submitting ? null : _submitForm,
                      child: submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Sign In'),
                    ),
                    const SizedBox(height: 8),
                    AuthErrorBanner(message: errorMessage),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: _continueAsCustomer,
                      child: const Text('Continue as Customer'),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.register),
                      child: const Text("Don't have an account? Register"),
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

  Future<void> _submitForm() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    ref.read(authSubmittingProvider.notifier).setSubmitting(true);
    ref.read(authErrorMessageProvider.notifier).clear();
    ref
        .read(customerDisplayNameProvider.notifier)
        .setFromEmail(_emailController.text);
    try {
      final role = await ref
          .read(authProvider.notifier)
          .signInWithEmailPassword(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) return;
      _navigateForRole(role);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      ref
          .read(authErrorMessageProvider.notifier)
          .setError(error.message.isEmpty
              ? 'Invalid email or password. Please try again.'
              : error.message);
    } finally {
      if (mounted) {
        ref.read(authSubmittingProvider.notifier).setSubmitting(false);
      }
    }
  }

  Future<void> _continueAsCustomer() async {
    try {
      final role = await ref
          .read(authProvider.notifier)
          .signInWithEmailPassword(
            email: 'customer@cafeteria.local',
            password: 'password123',
          );
      if (!mounted) return;
      _navigateForRole(role);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message.isEmpty
                ? 'Could not continue as customer.'
                : error.message,
          ),
        ),
      );
    }
  }

  void _navigateForRole(UserRole role) {
    switch (role) {
      case UserRole.customer:
        context.go(AppRoutes.home);
      case UserRole.staff:
        context.go(AppRoutes.staffDashboard);
      case UserRole.manager:
        context.go(AppRoutes.managerDashboard);
    }
  }
}
