import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/startup/startup_coordinator.dart';
import '../providers/auth_provider.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../../settings/utils/display_name_resolver.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _handledRouteMessage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_handledRouteMessage) {
      return;
    }

    final message = GoRouterState.of(context).uri.queryParameters['message'];
    if (message == 'account-created') {
      _handledRouteMessage = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _showSuccess('Account created successfully. You can now log in.');
      });
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_loading) return;
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    setState(() => _loading = true);
    try {
      final userProfile = await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);

      if (DisplayNameResolver.isUsable(userProfile.displayName)) {
        await ref
            .read(settingsProvider.notifier)
            .setDisplayName(userProfile.displayName);
        ref.invalidate(authStateProvider);
      }

      if (!mounted) return;
      context.go(StartupCoordinator.nextAppRoute());
    } catch (e) {
      final msg = e.toString();
      _showError(msg);

      // If error is email-not-verified, offer to resend verification
      if (msg.contains('Email not verified')) {
        // Show dialog offering to resend verification
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final resend = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Email Not Verified'),
              content: const Text('Your email is not verified. Would you like us to resend the verification email?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Resend')),
              ],
            ),
          );

          if (resend == true) {
            try {
              await ref.read(authRepositoryProvider).resendEmailVerification(email: email, password: password);
              if (!mounted) return;
              _showSuccess('Verification email resent. Check your inbox.');
            } catch (err) {
              if (!mounted) return;
              _showError(err.toString());
            }
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    try {
      final userProfile = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle();

      if (DisplayNameResolver.isUsable(userProfile.displayName)) {
        await ref
            .read(settingsProvider.notifier)
            .setDisplayName(userProfile.displayName);
        ref.invalidate(authStateProvider);
      }
      if (!mounted) return;
      context.go(StartupCoordinator.nextAppRoute());
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _googleLoading = false);
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inputTextColor =
        Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black;

    return Scaffold(
      appBar: AppBar(title: const Text('Sign In'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                const Text(
                  'Welcome Back',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to your account',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: emailController,
                  style: TextStyle(color: inputTextColor),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'Enter your email',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  style: TextStyle(color: inputTextColor),
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      final email = emailController.text.trim();
                      final inputController = TextEditingController(text: email);
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Reset Password'),
                          content: TextField(
                            controller: inputController,
                            decoration: const InputDecoration(hintText: 'Enter your email'),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                            ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Send')),
                          ],
                        ),
                      );

                      final entered = inputController.text.trim();
                      inputController.dispose();
                      if (confirm == true && entered.isNotEmpty) {
                        try {
                          await ref.read(authRepositoryProvider).resetPassword(email: entered);
                          if (!mounted) return;
                          _showSuccess('Password reset email sent. Check your inbox.');
                        } catch (err) {
                          if (!mounted) return;
                          _showError(err.toString());
                        }
                      }
                    },
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _signIn,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _loading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('Signing In...')
                            ],
                          )
                        : const Text(
                            'Sign In',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('Or continue with'),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _googleLoading ? null : _signInWithGoogle,
                    icon: _googleLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.account_circle),
                    label: const Text('Sign in with Google'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Don\'t have an account? '),
                    TextButton(
                      onPressed: () => context.push('/sign-up'),
                      child: const Text('Sign Up'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
