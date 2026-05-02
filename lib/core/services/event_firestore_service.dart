import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/events/data/models/event_model.dart';

class EventFirestoreService {
  static final _instance = EventFirestoreService._();

  EventFirestoreService._();

  factory EventFirestoreService() => _instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get the collection path for a user
  String _getUserEventsPath(String userId) => 'users/$userId/events';

  /// Add an event
  Future<EventEntry> addEvent(
    String userId,
    EventEntry event,
  ) async {
    try {
      final docRef =
          _firestore.collection(_getUserEventsPath(userId)).doc(event.id);

      await docRef.set({
        'title': event.title,
        'dateTime': Timestamp.fromDate(event.dateTime),
        'description': event.description,
        'venue': event.venue,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return event;
    } catch (e) {
      throw Exception('Failed to add event: ${e.toString()}');
    }
  }

  /// Update an event
  Future<void> updateEvent(
    String userId,
    EventEntry event,
  ) async {
    try {
      await _firestore
          .collection(_getUserEventsPath(userId))
          .doc(event.id)
          .update({
        'title': event.title,
        'dateTime': Timestamp.fromDate(event.dateTime),
        'description': event.description,
        'venue': event.venue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update event: ${e.toString()}');
    }
  }

  /// Delete an event
  Future<void> deleteEvent(String userId, String eventId) async {
    try {
      await _firestore
          .collection(_getUserEventsPath(userId))
          .doc(eventId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete event: ${e.toString()}');
    }
  }

  /// Get all events for a user
  Future<List<EventEntry>> getEvents(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_getUserEventsPath(userId))
          .orderBy('dateTime', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => EventEntry.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch events: ${e.toString()}');
    }
  }

  /// Get events stream (real-time updates)
  Stream<List<EventEntry>> getEventsStream(String userId) {
    return _firestore
        .collection(_getUserEventsPath(userId))
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EventEntry.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Get upcoming events
  Future<List<EventEntry>> getUpcomingEvents(String userId) async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection(_getUserEventsPath(userId))
          .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .orderBy('dateTime', descending: false)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => EventEntry.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch upcoming events: ${e.toString()}');
    }
  }

  /// Get events for a specific date
  Future<List<EventEntry>> getEventsForDate(
    String userId,
    DateTime date,
  ) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _firestore
          .collection(_getUserEventsPath(userId))
          .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('dateTime', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('dateTime', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => EventEntry.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch events for date: ${e.toString()}');
    }
  }

  /// Delete all events for a user
  Future<void> deleteAllEvents(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_getUserEventsPath(userId))
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete all events: ${e.toString()}');
    }
  }
}
