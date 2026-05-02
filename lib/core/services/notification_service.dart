import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../constants/app_storage_keys.dart';
import 'storage_service.dart';

enum TimetableReminder { oneHour, thirtyMinutes, custom }

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channelId = 'studyverse_channel';
  static const _channelName = 'StudyVerse Notifications';
  static const _channelDescription = 'Reminders for classes and events';
  static const _focusAudioChannelId = 'studyverse_focus_audio';
  static const _focusAudioChannelName = 'StudyVerse Focus Audio';
  static const _focusAudioChannelDescription = 'Focus music playback controls';
  static const _focusAudioNotificationId = 903001;
  static const _focusAudioPayload = 'focus_audio';

  static const String focusAudioToggleActionId = 'focus_audio_toggle';
  static const String focusAudioStopActionId = 'focus_audio_stop';

  static AndroidScheduleMode _androidScheduleMode =
      AndroidScheduleMode.inexactAllowWhileIdle;
  static Future<void> Function(String actionId)? _focusAudioActionHandler;

  static Future<void> init() async {
    tz.initializeTimeZones();
    await _configureLocalTimezone();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: android,
      iOS: darwin,
      macOS: darwin,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    await _configureAndroidScheduleMode();
  }

  static Future<void> requestPermissions() async {
    await _requestPermissions();
  }

  static void registerFocusAudioActionHandler(
    Future<void> Function(String actionId) handler,
  ) {
    _focusAudioActionHandler = handler;
  }

  static Future<void> _configureLocalTimezone() async {
    if (kIsWeb) return;

    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      // Fall back to the default (UTC) location if timezone detection fails.
    }
  }

  static Future<void> _requestPermissions() async {
    if (kIsWeb) return;

    // Android 13+ runtime permission
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }

    // iOS/macOS permissions
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  static NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
  }

  static Future<void> _configureAndroidScheduleMode() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final canExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;

    _androidScheduleMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static Future<void> requestExactAlarmsPermission() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();

    // Re-check after the user comes back to the app.
    await _configureAndroidScheduleMode();
  }

  static Future<void> scheduleOneTime({
    required String id,
    required String title,
    required String body,
    required DateTime dateTime,
    Duration reminderOffset = Duration.zero,
  }) async {
    if (!_notificationsEnabled) {
      return;
    }

    final scheduledDate = dateTime.subtract(reminderOffset);

    if (scheduledDate.isBefore(DateTime.now())) {
      return;
    }

    await _plugin.zonedSchedule(
      id: _idForEvent(id),
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: _details(),
      androidScheduleMode: _androidScheduleMode,
    );
  }

  static Future<void> scheduleWeekly({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required TimetableReminder reminder,
  }) async {
    if (!_notificationsEnabled) {
      return;
    }

    final now = DateTime.now();
    final next = scheduledDate.isBefore(now)
        ? scheduledDate.add(const Duration(days: 7))
        : scheduledDate;

    await _plugin.zonedSchedule(
      id: _idForTimetable(id, reminder),
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(next, tz.local),
      notificationDetails: _details(),
      androidScheduleMode: _androidScheduleMode,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  static Future<void> cancel(String id) async {
    await _plugin.cancel(id: _idForEvent(id));
  }

  static Future<void> cancelWeekly(
    String id,
    TimetableReminder reminder,
  ) async {
    await _plugin.cancel(id: _idForTimetable(id, reminder));
  }

  static Future<void> cancelTimetable(String id) async {
    await cancelWeekly(id, TimetableReminder.oneHour);
    await cancelWeekly(id, TimetableReminder.thirtyMinutes);
    await cancelWeekly(id, TimetableReminder.custom);
  }

  static Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
  }

  static Future<void> showFocusAudioControls({
    required String trackLabel,
    required bool isPlaying,
  }) async {
    if (kIsWeb || !_notificationsEnabled) {
      return;
    }

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _focusAudioChannelId,
        _focusAudioChannelName,
        channelDescription: _focusAudioChannelDescription,
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        enableVibration: false,
        onlyAlertOnce: true,
        ongoing: true,
        silent: true,
        showWhen: false,
        autoCancel: false,
        channelShowBadge: false,
        category: AndroidNotificationCategory.transport,
        actions: [
          AndroidNotificationAction(
            focusAudioToggleActionId,
            isPlaying ? 'Pause' : 'Play',
            cancelNotification: false,
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            focusAudioStopActionId,
            'Stop',
            cancelNotification: false,
            showsUserInterface: true,
          ),
        ],
      ),
    );

    await _plugin.show(
      id: _focusAudioNotificationId,
      title: 'Focus Music',
      body: isPlaying ? '$trackLabel is playing' : '$trackLabel is paused',
      notificationDetails: details,
      payload: _focusAudioPayload,
    );
  }

  static Future<void> hideFocusAudioControls() async {
    await _plugin.cancel(id: _focusAudioNotificationId);
  }

  /// Computes the next occurrence of a weekly class based on day and time.
  static DateTime nextWeeklyOccurrence({
    required String day,
    required String time,
  }) {
    final now = DateTime.now();
    final targetWeekday = _weekdayFromString(day);

    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    var scheduled = DateTime(now.year, now.month, now.day, hour, minute);

    final daysUntil = (targetWeekday - scheduled.weekday + 7) % 7;
    scheduled = scheduled.add(Duration(days: daysUntil));

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }

    return scheduled;
  }

  /// Computes the next weekly reminder time based on an offset.
  static DateTime nextWeeklyReminder({
    required String day,
    required String time,
    required Duration offset,
  }) {
    final classTime = nextWeeklyOccurrence(day: day, time: time);
    var reminderTime = classTime.subtract(offset);

    if (reminderTime.isBefore(DateTime.now())) {
      reminderTime = reminderTime.add(const Duration(days: 7));
    }

    return reminderTime;
  }

  static String formatLeadTime(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes <= 0) {
      return 'now';
    }
    if (minutes == 1440) {
      return '1 day';
    }
    if (minutes > 1440 && minutes % 1440 == 0) {
      final days = minutes ~/ 1440;
      return '$days days';
    }
    if (minutes >= 60 && minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    return minutes == 1 ? '1 minute' : '$minutes minutes';
  }

  static int _idForEvent(String id) {
    return _hashToId('event:$id');
  }

  static int _idForTimetable(String id, TimetableReminder reminder) {
    return _hashToId('timetable:$id:${reminder.name}');
  }

  static int _hashToId(String input) {
    const int fnvPrime = 0x01000193;
    int hash = 0x811C9DC5;

    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * fnvPrime) & 0xFFFFFFFF;
    }

    final int id = hash & 0x7FFFFFFF;
    return id == 0 ? 1 : id;
  }

  static int _weekdayFromString(String day) {
    switch (day.toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        throw ArgumentError('Invalid weekday: $day');
    }
  }

  static bool get _notificationsEnabled {
    return LocalStorage.getValue(
          AppStorageKeys.notificationsEnabled,
          defaultValue: true,
        ) ==
        true;
  }

  static Future<void> _handleNotificationResponse(
    NotificationResponse response,
  ) async {
    final actionId = response.actionId;
    if (response.payload != _focusAudioPayload ||
        actionId == null ||
        actionId.isEmpty) {
      return;
    }

    await _focusAudioActionHandler?.call(actionId);
  }
}
