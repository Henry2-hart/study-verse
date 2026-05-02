import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/event_firestore_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../data/models/event_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final eventProvider = StateNotifierProvider<EventNotifier, List<EventEntry>>((
  ref,
) {
  return EventNotifier(ref);
});

enum EventDeleteMode {
  localOnly,
  forever,
}

class EventNotifier extends StateNotifier<List<EventEntry>> {
  EventNotifier(this._ref) : super([]) {
    _initialize();
  }

  final Ref _ref;

  final box = Hive.box<EventEntry>('events');
  List<dynamic> _sortedKeys = [];

  Future<void> _initialize() async {
    loadEvents();
    await _rescheduleAll();
  }

  void loadEvents() {
    final entries = box.toMap().entries.toList()
      ..sort((a, b) => a.value.dateTime.compareTo(b.value.dateTime));

    _sortedKeys = entries.map((entry) => entry.key).toList();
    state = entries.map((entry) => entry.value).toList();
  }

  Future<void> addEvent(EventEntry event) async {
    await box.add(event);
    await _scheduleEventNotification(event);
    loadEvents();

    try {
      final user = _ref.read(currentUserProvider);
      if (user != null) {
        await EventFirestoreService().addEvent(user.uid, event);
      }
    } catch (_) {
      // Firestore will queue writes when offline
    }
  }

  Future<void> updateEvent(int index, EventEntry event) async {
    if (index < 0 || index >= _sortedKeys.length) {
      return;
    }

    final key = _sortedKeys[index];
    final existing = state[index];

    await NotificationService.cancel(existing.id);
    await box.put(key, event);
    await _scheduleEventNotification(event);
    loadEvents();

    try {
      final user = _ref.read(currentUserProvider);
      if (user != null) {
        await EventFirestoreService().updateEvent(user.uid, event);
      }
    } catch (_) {}
  }

  Future<void> deleteEvent(
    int index, {
    EventDeleteMode mode = EventDeleteMode.forever,
  }) async {
    if (index < 0 || index >= _sortedKeys.length) {
      return;
    }

    final key = _sortedKeys[index];
    final existing = state[index];

    await NotificationService.cancel(existing.id);
    await box.delete(key);
    loadEvents();

    if (mode == EventDeleteMode.forever) {
      try {
        final user = _ref.read(currentUserProvider);
        if (user != null) {
          await EventFirestoreService().deleteEvent(user.uid, existing.id);
        }
      } catch (_) {}
    }
  }

  Future<void> _rescheduleAll() async {
    for (final event in state) {
      await NotificationService.cancel(event.id);
      await _scheduleEventNotification(event);
    }
  }

  Future<void> rescheduleNotifications() async {
    await _rescheduleAll();
  }

  Future<void> _scheduleEventNotification(EventEntry event) async {
    final preferredOffset = _eventReminderOffset;
    final offset = event.dateTime.subtract(preferredOffset).isAfter(
              DateTime.now(),
            )
        ? preferredOffset
        : Duration.zero;
    await NotificationService.scheduleOneTime(
      id: event.id,
      title: event.title,
      body: _eventReminderBody(event, offset),
      dateTime: event.dateTime,
      reminderOffset: offset,
    );
  }

  Duration get _eventReminderOffset {
    final rawMinutes = LocalStorage.getValue(
      AppStorageKeys.eventReminderLeadTimeMinutes,
    );
    if (rawMinutes is num && rawMinutes > 0) {
      return Duration(minutes: rawMinutes.toInt());
    }
    return Duration.zero;
  }

  String _eventReminderBody(EventEntry event, Duration offset) {
    if (offset == Duration.zero) {
      return event.description;
    }

    final leadTime = NotificationService.formatLeadTime(offset);
    final description = event.description.trim();
    if (description.isEmpty) {
      return 'Starts in $leadTime at ${event.venue}';
    }

    return 'Starts in $leadTime at ${event.venue} - $description';
  }
}
