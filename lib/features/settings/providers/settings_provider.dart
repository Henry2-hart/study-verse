import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_storage_keys.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../events/presentation/providers/event_provider.dart';
import '../../timetable/providers/timetable_provider.dart';
import '../data/models/app_settings.dart';

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((
  ref,
) {
  return SettingsNotifier(ref);
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._ref) : super(const AppSettings.initial()) {
    _load();
  }

  final Ref _ref;

  void _load() {
    final themeModeName =
        LocalStorage.getValue(
              AppStorageKeys.themeMode,
              defaultValue: ThemeMode.dark.name,
            )
            as String;

    final rawAvatarBytes = LocalStorage.getValue(AppStorageKeys.avatarBytes);
    final rawDisplayName = LocalStorage.getValue(AppStorageKeys.displayName);
    final rawFocusMinutes = LocalStorage.getValue(
      AppStorageKeys.defaultFocusMinutes,
      defaultValue: 25,
    );
    final rawEventReminderMinutes = LocalStorage.getValue(
      AppStorageKeys.eventReminderLeadTimeMinutes,
    );
    final rawTimetableReminderMinutes = LocalStorage.getValue(
      AppStorageKeys.timetableReminderLeadTimeMinutes,
    );

    state = AppSettings(
      themeMode: _themeModeFromName(themeModeName),
      notificationsEnabled:
          LocalStorage.getValue(
                AppStorageKeys.notificationsEnabled,
                defaultValue: true,
              )
              as bool,
      avatarBytes: _intListOrNull(rawAvatarBytes),
      displayName: rawDisplayName is String && rawDisplayName.trim().isNotEmpty
          ? rawDisplayName.trim()
          : null,
      defaultFocusMinutes: rawFocusMinutes is int && rawFocusMinutes > 0
          ? rawFocusMinutes
          : 25,
      eventReminderLeadTimeMinutes: _positiveIntOrNull(
        rawEventReminderMinutes,
      ),
      timetableReminderLeadTimeMinutes: _positiveIntOrNull(
        rawTimetableReminderMinutes,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    state = state.copyWith(themeMode: themeMode);
    await LocalStorage.setValue(AppStorageKeys.themeMode, themeMode.name);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    state = state.copyWith(notificationsEnabled: enabled);
    await LocalStorage.setValue(AppStorageKeys.notificationsEnabled, enabled);

    if (enabled) {
      await NotificationService.requestPermissions();
      await LocalStorage.setNotificationsPermissionRequested();
      await _rescheduleStudyNotifications();
      return;
    }

    await NotificationService.cancelAllNotifications();
  }

  Future<void> setAvatarBytes(List<int>? bytes) async {
    state = state.copyWith(avatarBytes: bytes);
    if (bytes == null || bytes.isEmpty) {
      await LocalStorage.deleteValue(AppStorageKeys.avatarBytes);
      return;
    }
    await LocalStorage.setValue(AppStorageKeys.avatarBytes, bytes);
  }

  Future<void> setDisplayName(String? value) async {
    final normalized = value?.trim();
    state = state.copyWith(
      displayName: normalized == null || normalized.isEmpty ? null : normalized,
    );

    if (normalized == null || normalized.isEmpty) {
      await LocalStorage.deleteValue(AppStorageKeys.displayName);
      return;
    }

    await LocalStorage.setValue(AppStorageKeys.displayName, normalized);
  }

  Future<void> setDefaultFocusMinutes(int minutes) async {
    final normalized = minutes.clamp(5, 240).toInt();
    state = state.copyWith(defaultFocusMinutes: normalized);
    await LocalStorage.setValue(AppStorageKeys.defaultFocusMinutes, normalized);
  }

  Future<void> setEventReminderLeadTimeMinutes(int? minutes) async {
    final normalized = _normalizeReminderMinutes(minutes);
    state = state.copyWith(eventReminderLeadTimeMinutes: normalized);

    if (normalized == null) {
      await LocalStorage.deleteValue(
        AppStorageKeys.eventReminderLeadTimeMinutes,
      );
    } else {
      await LocalStorage.setValue(
        AppStorageKeys.eventReminderLeadTimeMinutes,
        normalized,
      );
    }

    if (state.notificationsEnabled) {
      await _ref.read(eventProvider.notifier).rescheduleNotifications();
    }
  }

  Future<void> setTimetableReminderLeadTimeMinutes(int? minutes) async {
    final normalized = _normalizeReminderMinutes(minutes);
    state = state.copyWith(timetableReminderLeadTimeMinutes: normalized);

    if (normalized == null) {
      await LocalStorage.deleteValue(
        AppStorageKeys.timetableReminderLeadTimeMinutes,
      );
    } else {
      await LocalStorage.setValue(
        AppStorageKeys.timetableReminderLeadTimeMinutes,
        normalized,
      );
    }

    if (state.notificationsEnabled) {
      await _ref.read(timetableProvider.notifier).rescheduleNotifications();
    }
  }

  static ThemeMode _themeModeFromName(String name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  static List<int>? _intListOrNull(dynamic value) {
    if (value is List) {
      return value.whereType<num>().map((item) => item.toInt()).toList();
    }
    return null;
  }

  static int? _positiveIntOrNull(dynamic value) {
    if (value is num && value > 0) {
      return value.toInt();
    }
    return null;
  }

  static int? _normalizeReminderMinutes(int? minutes) {
    if (minutes == null || minutes <= 0) {
      return null;
    }
    return minutes.clamp(1, 24 * 60).toInt();
  }

  Future<void> _rescheduleStudyNotifications() async {
    await _ref.read(timetableProvider.notifier).rescheduleNotifications();
    await _ref.read(eventProvider.notifier).rescheduleNotifications();
  }
}
