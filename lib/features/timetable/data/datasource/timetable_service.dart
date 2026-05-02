import 'package:hive/hive.dart';
import '../models/timetable_model.dart';

class TimetableService {
  static final _box = Hive.box<TimetableEntry>('timetable');

  static List<TimetableEntry> getAll() {
    return _box.values.toList();
  }

  static void add(TimetableEntry entry) {
    _box.add(entry);
  }

  static void delete(int index) {
    _box.deleteAt(index);
  }
}