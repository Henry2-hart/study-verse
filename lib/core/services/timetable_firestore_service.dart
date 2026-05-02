import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/timetable/data/models/timetable_model.dart';

class TimetableFirestoreService {
  static final _instance = TimetableFirestoreService._();

  TimetableFirestoreService._();

  factory TimetableFirestoreService() => _instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get the collection path for a user
  String _getUserTimetablePath(String userId) =>
      'users/$userId/timetable';

  /// Add a timetable entry
  Future<TimetableEntry> addEntry(
    String userId,
    TimetableEntry entry,
  ) async {
    try {
      final docRef = _firestore
          .collection(_getUserTimetablePath(userId))
          .doc(entry.id);

      await docRef.set({
        'subject': entry.subject,
        'day': entry.day,
        'startTime': entry.startTime,
        'endTime': entry.endTime,
        'venue': entry.venue,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return entry;
    } catch (e) {
      throw Exception('Failed to add timetable entry: ${e.toString()}');
    }
  }

  /// Update a timetable entry
  Future<void> updateEntry(
    String userId,
    TimetableEntry entry,
  ) async {
    try {
      await _firestore
          .collection(_getUserTimetablePath(userId))
          .doc(entry.id)
          .update({
        'subject': entry.subject,
        'day': entry.day,
        'startTime': entry.startTime,
        'endTime': entry.endTime,
        'venue': entry.venue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update timetable entry: ${e.toString()}');
    }
  }

  /// Delete a timetable entry
  Future<void> deleteEntry(String userId, String entryId) async {
    try {
      await _firestore
          .collection(_getUserTimetablePath(userId))
          .doc(entryId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete timetable entry: ${e.toString()}');
    }
  }

  /// Get all timetable entries for a user
  Future<List<TimetableEntry>> getEntries(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_getUserTimetablePath(userId))
          .get();

      return snapshot.docs
          .map((doc) => TimetableEntry.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch timetable entries: ${e.toString()}');
    }
  }

  /// Get timetable entries stream (real-time updates)
  Stream<List<TimetableEntry>> getEntriesStream(String userId) {
    return _firestore
        .collection(_getUserTimetablePath(userId))
        .orderBy('day')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TimetableEntry.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Get entries for a specific day
  Future<List<TimetableEntry>> getEntriesForDay(
    String userId,
    String day,
  ) async {
    try {
      final snapshot = await _firestore
          .collection(_getUserTimetablePath(userId))
          .where('day', isEqualTo: day)
          .orderBy('startTime')
          .get();

      return snapshot.docs
          .map((doc) => TimetableEntry.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      throw Exception(
          'Failed to fetch timetable entries for day: ${e.toString()}');
    }
  }

  /// Delete all timetable entries for a user
  Future<void> deleteAllEntries(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_getUserTimetablePath(userId))
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete all timetable entries: ${e.toString()}');
    }
  }
}
