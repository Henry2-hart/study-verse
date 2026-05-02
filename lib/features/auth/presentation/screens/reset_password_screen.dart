import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String? oobCode;

  const ResetPasswordScreen({super.key, this.oobCode});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit(String oobCode) async {
    final pwd = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();
    if (pwd.isEmpty || confirm.isEmpty) {
      _show('Enter and confirm your new password');
      return;
    }
    if (pwd != confirm) {
      _show('Passwords do not match');
      return;
    }

    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.confirmPasswordReset(code: oobCode, newPassword: pwd);
      if (!mounted) return;
      _show('Password reset successful. Please sign in.');
      context.go('/sign-in?message=password-reset');
    } catch (e) {
      _show('Failed to reset password: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final oobCode = widget.oobCode ?? GoRouterState.of(context).uri.queryParameters['oobCode'];

    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 24),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm Password'),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : () {
                    if (oobCode == null || oobCode.isEmpty) {
                      _show('Invalid or missing reset code.');
                      return;
                    }
                    _submit(oobCode);
                  },
                  child: _loading ? const CircularProgressIndicator() : const Text('Set new password'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
