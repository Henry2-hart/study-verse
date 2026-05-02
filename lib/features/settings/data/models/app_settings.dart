import 'package:flutter/material.dart';

@immutable
class AppSettings {
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final List<int>? avatarBytes;
  final String? displayName;
  final int defaultFocusMinutes;
  final int? eventReminderLeadTimeMinutes;
  final int? timetableReminderLeadTimeMinutes;

  const AppSettings({
    required this.themeMode,
    required this.notificationsEnabled,
    required this.avatarBytes,
    required this.displayName,
    required this.defaultFocusMinutes,
    required this.eventReminderLeadTimeMinutes,
    required this.timetableReminderLeadTimeMinutes,
  });

  const AppSettings.initial()
    : themeMode = ThemeMode.dark,
      notificationsEnabled = true,
      avatarBytes = null,
      displayName = null,
      defaultFocusMinutes = 25,
      eventReminderLeadTimeMinutes = null,
      timetableReminderLeadTimeMinutes = null;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    Object? avatarBytes = _sentinel,
    Object? displayName = _sentinel,
    int? defaultFocusMinutes,
    Object? eventReminderLeadTimeMinutes = _sentinel,
    Object? timetableReminderLeadTimeMinutes = _sentinel,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      avatarBytes: identical(avatarBytes, _sentinel)
          ? this.avatarBytes
          : avatarBytes as List<int>?,
      displayName: identical(displayName, _sentinel)
          ? this.displayName
          : displayName as String?,
      defaultFocusMinutes: defaultFocusMinutes ?? this.defaultFocusMinutes,
      eventReminderLeadTimeMinutes:
          identical(eventReminderLeadTimeMinutes, _sentinel)
              ? this.eventReminderLeadTimeMinutes
              : eventReminderLeadTimeMinutes as int?,
      timetableReminderLeadTimeMinutes:
          identical(timetableReminderLeadTimeMinutes, _sentinel)
              ? this.timetableReminderLeadTimeMinutes
              : timetableReminderLeadTimeMinutes as int?,
    );
  }
}

const Object _sentinel = Object();
