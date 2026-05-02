import 'package:hive/hive.dart';

part 'note_model.g.dart';

@HiveType(typeId: 3)
class Note extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String collectionId;

  @HiveField(2)
  String title;

  @HiveField(3)
  String content;

  @HiveField(4)
  List<String> attachments; // file paths

  @HiveField(5)
  final DateTime createdAt;

  Note({
    required this.id,
    required this.collectionId,
    required this.title,
    required this.content,
    this.attachments = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
