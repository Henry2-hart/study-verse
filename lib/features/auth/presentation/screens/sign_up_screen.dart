import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/startup/startup_coordinator.dart';
import '../providers/auth_provider.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../../settings/utils/display_name_resolver.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;

  // Password policy flags
  bool _hasUppercase = false;
  bool _hasLowercase = false;
  bool _hasNumber = false;
  bool _hasSpecial = false;
  bool _hasMinLength = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    passwordController.addListener(_updatePasswordValidation);
    confirmPasswordController.addListener(() {
      setState(() {});
    });
  }

  void _updatePasswordValidation() {
    final pwd = passwordController.text;
    final hasUpper = pwd.contains(RegExp(r'[A-Z]'));
    final hasLower = pwd.contains(RegExp(r'[a-z]'));
    final hasNum = pwd.contains(RegExp(r'[0-9]'));
    final hasSpec = pwd.contains(RegExp(r'[!@#\$%\^&*(),.?":{}|<>\[\]\\/\-_=+;]'));
    final hasLen = pwd.length >= 8;

    setState(() {
      _hasUppercase = hasUpper;
      _hasLowercase = hasLower;
      _hasNumber = hasNum;
      _hasSpecial = hasSpec;
      _hasMinLength = hasLen;
    });
  }

  Future<void> _signUp() async {
    if (_loading) return;
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (name.isEmpty) {
      _showError('Please enter your full name');
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    // Validate password policy
    if (!(_hasUppercase && _hasLowercase && _hasNumber && _hasSpecial && _hasMinLength)) {
      _showError('Password does not meet the required complexity.');
      return;
    }

    if (password != confirmPasswordController.text) {
      _showError('Passwords do not match');
      return;
    }

    setState(() => _loading = true);
    try {
      final userProfile = await ref.read(authRepositoryProvider).signUp(
        email: email,
        password: password,
        displayName: name,
      );

      if (DisplayNameResolver.isUsable(userProfile.displayName)) {
        await ref
            .read(settingsProvider.notifier)
            .setDisplayName(userProfile.displayName);
        ref.invalidate(authStateProvider);
      }

      // After signup we navigate users to the check-email screen where they
      // can resend verification and follow instructions. Keep the user signed
      // in so we can resend verification without requiring a password.
      if (!mounted) return;
      context.go('/check-email', extra: {'email': email});
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _signUpWithGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    try {
      final userProfile = await ref.read(authRepositoryProvider).signInWithGoogle();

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

  @override
  Widget build(BuildContext context) {
    final inputTextColor =
        Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black;

    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign up to get started',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: nameController,
                  style: TextStyle(color: inputTextColor),
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    hintText: 'Enter your full name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 16),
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
                    hintText: 'At least 8 characters',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPasswordController,
                  style: TextStyle(color: inputTextColor),
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 12),
                _PasswordPolicyBar(
                  hasUppercase: _hasUppercase,
                  hasLowercase: _hasLowercase,
                  hasNumber: _hasNumber,
                  hasSpecial: _hasSpecial,
                  hasMinLength: _hasMinLength,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _signUp,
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
                              Text('Creating Account...')
                            ],
                          )
                        : const Text(
                            'Sign Up',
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
                      child: Text('Or sign up with'),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _googleLoading ? null : _signUpWithGoogle,
                    icon: _googleLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.account_circle),
                    label: const Text('Sign up with Google'),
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
                    const Text('Already have an account? '),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Sign In'),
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

class _PasswordPolicyBar extends StatelessWidget {
  const _PasswordPolicyBar({
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.hasSpecial,
    required this.hasMinLength,
  });

  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool hasSpecial;
  final bool hasMinLength;

  @override
  Widget build(BuildContext context) {
    final segments = [
      hasUppercase,
      hasLowercase,
      hasNumber,
      hasSpecial,
      hasMinLength,
    ];
    final metCount = segments.where((s) => s).length;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Row(
            children: List.generate(
              segments.length,
              (i) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: segments[i]
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).dividerColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 6,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: metCount / segments.length,
                backgroundColor:
                  Theme.of(context).dividerColor.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
