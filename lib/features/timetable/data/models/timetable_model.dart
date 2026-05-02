import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'timetable_model.g.dart';

final _uuid = Uuid();

@HiveType(typeId: 0)
class TimetableEntry extends HiveObject {
  @HiveField(0)
  String subject;

  @HiveField(1)
  String day; // Monday, Tuesday...

  @HiveField(2)
  String startTime;

  @HiveField(3)
  String endTime;

  @HiveField(4)
  final String venue;

  @HiveField(5)
  final String id;

  TimetableEntry({
    String? id,
    required this.subject,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.venue,
  }) : id = id ?? _uuid.v4();

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'day': day,
      'startTime': startTime,
      'endTime': endTime,
      'venue': venue,
    };
  }

  factory TimetableEntry.fromMap(String id, Map<String, dynamic> map) {
    return TimetableEntry(
      id: id,
      subject: (map['subject'] ?? '') as String,
      day: (map['day'] ?? '') as String,
      startTime: (map['startTime'] ?? '') as String,
      endTime: (map['endTime'] ?? '') as String,
      venue: (map['venue'] ?? '') as String,
    );
  }
}
