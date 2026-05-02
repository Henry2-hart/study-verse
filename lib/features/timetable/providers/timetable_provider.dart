import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_storage_keys.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/timetable_model.dart';

final timetableProvider =
    StateNotifierProvider<TimetableNotifier, List<TimetableEntry>>(
  (ref) => TimetableNotifier(ref),
);

class TimetableNotifier extends StateNotifier<List<TimetableEntry>> {
  TimetableNotifier(this._ref) : super([]) {
    _initialize();
  }

  final Ref _ref;

  final box = Hive.box<TimetableEntry>('timetable');

  Future<void> _initialize() async {
    load();
    await _rescheduleAll();
  }

  void load() {
    state = box.values.toList();
  }

  Future<void> addEntry(TimetableEntry entry) async {
    if (_hasConflict(entry)) {
      throw Exception('Time conflict detected');
    }

    await box.add(entry);
    await _scheduleClassNotifications(entry);
    load();

    try {
      final user = _ref.read(currentUserProvider);
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('timetable')
            .doc(entry.id)
            .set(entry.toMap());
      }
    } catch (_) {
      // Firestore will handle offline persistence / retries.
    }
  }

  Future<void> updateEntry(int index, TimetableEntry entry) async {
    if (_hasConflict(entry, ignoreIndex: index)) {
      throw Exception('Time conflict detected');
    }

    if (index < 0 || index >= state.length) {
      return;
    }

    final existing = state[index];
    await _cancelClassNotifications(existing.id);
    await box.putAt(index, entry);
    await _scheduleClassNotifications(entry);
    load();

    try {
      final user = _ref.read(currentUserProvider);
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('timetable')
            .doc(entry.id)
            .set(entry.toMap());
      }
    } catch (_) {}
  }

  Future<void> deleteEntry(int index) async {
    if (index < 0 || index >= state.length) {
      return;
    }

    final existing = state[index];
    await _cancelClassNotifications(existing.id);
    await box.deleteAt(index);
    load();

    try {
      final user = _ref.read(currentUserProvider);
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('timetable')
            .doc(existing.id)
            .delete();
      }
    } catch (_) {}
  }

  bool _hasConflict(TimetableEntry newEntry, {int? ignoreIndex}) {
    final sameDay = state
        .asMap()
        .entries
        .where((entry) {
          return entry.value.day == newEntry.day && entry.key != ignoreIndex;
        })
        .map((entry) => entry.value);

    int start(String time) {
      final parts = time.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final newStart = start(newEntry.startTime);
    final newEnd = start(newEntry.endTime);

    for (final entry in sameDay) {
      final existingStart = start(entry.startTime);
      final existingEnd = start(entry.endTime);
      final overlap = newStart < existingEnd && newEnd > existingStart;

      if (overlap) {
        return true;
      }
    }

    return false;
  }

  Future<void> _scheduleClassNotifications(TimetableEntry entry) async {
    final customOffset = _customReminderOffset;
    if (customOffset != null) {
      final customReminder = NotificationService.nextWeeklyReminder(
        day: entry.day,
        time: entry.startTime,
        offset: customOffset,
      );
      final leadTime = NotificationService.formatLeadTime(customOffset);

      await NotificationService.scheduleWeekly(
        id: entry.id,
        title: 'Upcoming Class',
        body: '${entry.subject} in $leadTime at ${entry.venue}',
        scheduledDate: customReminder,
        reminder: TimetableReminder.custom,
      );
      return;
    }

    final oneHourBefore = NotificationService.nextWeeklyReminder(
      day: entry.day,
      time: entry.startTime,
      offset: const Duration(hours: 1),
    );

    final thirtyMinutesBefore = NotificationService.nextWeeklyReminder(
      day: entry.day,
      time: entry.startTime,
      offset: const Duration(minutes: 30),
    );

    await NotificationService.scheduleWeekly(
      id: entry.id,
      title: 'Upcoming Class',
      body: '${entry.subject} in 1 hour at ${entry.venue}',
      scheduledDate: oneHourBefore,
      reminder: TimetableReminder.oneHour,
    );

    await NotificationService.scheduleWeekly(
      id: entry.id,
      title: 'Class Reminder',
      body: '${entry.subject} in 30 minutes',
      scheduledDate: thirtyMinutesBefore,
      reminder: TimetableReminder.thirtyMinutes,
    );
  }

  Future<void> _cancelClassNotifications(String id) async {
    await NotificationService.cancelTimetable(id);
  }

  Future<void> _rescheduleAll() async {
    for (final entry in state) {
      await _cancelClassNotifications(entry.id);
      await _scheduleClassNotifications(entry);
    }
  }

  Future<void> rescheduleNotifications() async {
    await _rescheduleAll();
  }

  Duration? get _customReminderOffset {
    final rawMinutes = LocalStorage.getValue(
      AppStorageKeys.timetableReminderLeadTimeMinutes,
    );
    if (rawMinutes is num && rawMinutes > 0) {
      return Duration(minutes: rawMinutes.toInt());
    }
    return null;
  }
}
