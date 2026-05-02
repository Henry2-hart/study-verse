import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

part 'event_model.g.dart';

final _uuid = Uuid();

@HiveType(typeId: 1)
class EventEntry {
  @HiveField(0)
  final String title;

  @HiveField(1)
  final DateTime dateTime;

  @HiveField(2)
  final String description;

  @HiveField(3)
  final String venue;

  @HiveField(4)
  final String id;

  EventEntry({
    String? id,
    required this.title,
    required this.dateTime,
    required this.description,
    required this.venue,
  }) : id = id ?? _uuid.v4();

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'dateTime': dateTime.toIso8601String(),
      'description': description,
      'venue': venue,
    };
  }

  factory EventEntry.fromMap(String id, Map<String, dynamic> map) {
    return EventEntry(
      id: id,
      title: (map['title'] ?? '') as String,
      dateTime: _dateFromTimestamp(map['dateTime']),
      description: (map['description'] ?? '') as String,
      venue: (map['venue'] ?? '') as String,
    );
  }

  static DateTime _dateFromTimestamp(dynamic value) {
    if (value is DateTime) {
      return value;
    }
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
