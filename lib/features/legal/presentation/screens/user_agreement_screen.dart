import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/services/storage_service.dart';

class UserAgreementScreen extends StatefulWidget {
  const UserAgreementScreen({super.key});

  @override
  State<UserAgreementScreen> createState() => _UserAgreementScreenState();
}

class _UserAgreementScreenState extends State<UserAgreementScreen> {
  bool _accepted = false;
  bool _saving = false;

  Future<void> _continue() async {
    if (!_accepted || _saving) return;

    setState(() => _saving = true);

    await LocalStorage.setUserAgreementAccepted();
    await _maybeRequestNotificationPermission();

    if (!mounted) return;

    context.go('/dashboard');
  }

  Future<void> _maybeRequestNotificationPermission() async {
    if (LocalStorage.isNotificationsPermissionRequested()) return;

    try {
      await NotificationService.requestPermissions();
      await LocalStorage.setNotificationsPermissionRequested();
    } catch (_) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/logo.png',
                        width: 54,
                        height: 54,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'StudyVerse Legal Agreement',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Text(
                    'Please read the following Terms & Conditions and Privacy Policy carefully before using StudyVerse.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.7),
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 20),

                  _Section(
                    title: '1. Introduction',
                    content:
                        'These Terms govern your use of StudyVerse (“App”, “Service”). By using StudyVerse, you agree to these Terms. StudyVerse is a productivity tool for managing study schedules, tasks, and learning activities.',
                  ),

                  _Section(
                    title: '2. Eligibility & Use',
                    content:
                        'You must use StudyVerse only for lawful educational and productivity purposes. You must not misuse the App or violate any laws or institutional policies. We may restrict access if misuse is detected.',
                  ),

                  _Section(
                    title: '3. User Responsibilities',
                    content:
                        'You are responsible for all data entered into the App. You must ensure accuracy of schedules, tasks, and reminders. You must not upload illegal, harmful, or infringing content.',
                  ),

                  _Section(
                    title: '4. Features & Availability',
                    content:
                        'StudyVerse provides planning and reminder tools. Features may change or be unavailable at any time. Performance may depend on device, OS, or network conditions.',
                  ),

                  _Section(
                    title: '5. Intellectual Property',
                    content:
                        'All branding, design, and code belong to the developer. You may not copy, modify, or distribute any part of the App without permission.',
                  ),

                  _Section(
                    title: '6. Termination',
                    content:
                        'You may stop using StudyVerse at any time. We may suspend access if these Terms are violated or for legal/security reasons.',
                  ),

                  _Section(
                    title: '7. Limitation of Liability',
                    content:
                        'StudyVerse is provided without warranties. We are not liable for missed reminders, data loss, or consequences resulting from use of the App.',
                  ),

                  _Section(
                    title: '8. Privacy Policy',
                    content:
                        'We collect data you provide (account info, schedules, tasks) and limited device data (usage, crash logs). Data is used to operate and improve the App. We do not sell your data.',
                  ),

                  _Section(
                    title: '9. Data Storage',
                    content:
                        'Data may be stored locally or synced securely via Firebase if enabled. You control permissions such as notifications and sync settings.',
                  ),

                  _Section(
                    title: '10. Data Sharing',
                    content:
                        'We only share data with service providers (e.g., Firebase) or when required by law. We never sell personal data.',
                  ),

                  _Section(
                    title: '11. Your Rights',
                    content:
                        'You may access, update, or delete your data where supported. You can manage permissions via device or app settings.',
                  ),

                  _Section(
                    title: '12. Third-Party Services',
                    content:
                        'StudyVerse may use third-party services like Firebase for authentication, storage, and analytics under their own privacy policies.',
                  ),

                  _Section(
                    title: '13. Changes',
                    content:
                        'We may update these Terms and Privacy Policy at any time. Continued use of the App means you accept the updated version.',
                  ),

                  _Section(
                    title: '14. Contact',
                    content:
                        'For questions, contact the developer through the official support channel inside the App.',
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colors.onSurface.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    value: _accepted,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _accepted = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'I agree to the Terms & Conditions and Privacy Policy',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _accepted && !_saving ? _continue : null,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Agree and Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String content;

  const _Section({
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.4,
              color: colors.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}