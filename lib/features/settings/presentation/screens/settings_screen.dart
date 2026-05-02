import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<int> _focusOptions = [15, 25, 45, 60, 90, 120];
  static const int _defaultReminderOption = -1;
  static const List<int> _eventReminderOptions = [
    _defaultReminderOption,
    5,
    10,
    15,
    30,
    60,
    120,
    1440,
  ];
  static const List<int> _timetableReminderOptions = [
    _defaultReminderOption,
    10,
    15,
    30,
    45,
    60,
    120,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    final topContentInset = AppTheme.contentTopInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Settings'), centerTitle: true),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topContentInset, 16, 24),
            children: [
              const SizedBox(height: 16),
              _SettingsPanel(
                title: 'Appearance',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: const Color(0xFFFF8F00),
                  value: settings.themeMode == ThemeMode.dark,
                  onChanged: (value) {
                    ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
                  },
                  title: Text(
                    'Dark Mode',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  subtitle: Text(
                    'Switch the app between the dark and light themes.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _SettingsPanel(
                title: 'Notifications',
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: const Color(0xFFFF8F00),
                      value: settings.notificationsEnabled,
                      onChanged: (value) {
                        ref
                            .read(settingsProvider.notifier)
                            .setNotificationsEnabled(value);
                      },
                      title: Text(
                        'Study Reminders',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        'Turn event and timetable reminder notifications on or off.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: settings.notificationsEnabled
                          ? NotificationService.requestExactAlarmsPermission
                          : null,
                      icon: const Icon(Icons.alarm_on_outlined),
                      label: Text(
                        'Improve Reminder Accuracy',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ReminderDropdown(
                      title: 'Event reminder timing',
                      value: settings.eventReminderLeadTimeMinutes ??
                          _defaultReminderOption,
                      options: _eventReminderOptions,
                      defaultLabel: 'Default: at event time',
                      onChanged: (value) {
                        ref
                            .read(settingsProvider.notifier)
                            .setEventReminderLeadTimeMinutes(
                              value == _defaultReminderOption ? null : value,
                            );
                      },
                    ),
                    const SizedBox(height: 16),
                    _ReminderDropdown(
                      title: 'Class reminder timing',
                      value: settings.timetableReminderLeadTimeMinutes ??
                          _defaultReminderOption,
                      options: _timetableReminderOptions,
                      defaultLabel: 'Default: 1 hour and 30 minutes',
                      onChanged: (value) {
                        ref
                            .read(settingsProvider.notifier)
                            .setTimetableReminderLeadTimeMinutes(
                              value == _defaultReminderOption ? null : value,
                            );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SettingsPanel(
                title: 'Focus Mode',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Default study session length',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: settings.defaultFocusMinutes,
                      dropdownColor: Theme.of(context).cardColor,
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: InputDecoration(
                        labelText: 'Focus duration',
                      ),
                      items: _focusOptions
                          .map(
                            (minutes) => DropdownMenuItem<int>(
                              value: minutes,
                              child: Text('$minutes minutes'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        ref
                            .read(settingsProvider.notifier)
                            .setDefaultFocusMinutes(value);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderDropdown extends StatelessWidget {
  const _ReminderDropdown({
    required this.title,
    required this.value,
    required this.options,
    required this.defaultLabel,
    required this.onChanged,
  });

  final String title;
  final int value;
  final List<int> options;
  final String defaultLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      dropdownColor: Theme.of(context).cardColor,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        labelText: title,
        prefixIcon: const Icon(Icons.schedule_rounded),
      ),
      items: options
          .map(
            (minutes) => DropdownMenuItem<int>(
              value: minutes,
              child: Text(_labelFor(minutes)),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value == null) {
          return;
        }
        onChanged(value);
      },
    );
  }

  String _labelFor(int minutes) {
    if (minutes == SettingsScreen._defaultReminderOption) {
      return defaultLabel;
    }
    if (minutes == 1440) {
      return '1 day before';
    }
    if (minutes >= 60 && minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return hours == 1 ? '1 hour before' : '$hours hours before';
    }
    return '$minutes minutes before';
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
