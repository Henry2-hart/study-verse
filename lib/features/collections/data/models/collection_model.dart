import 'package:hive/hive.dart';

part 'collection_model.g.dart';

@HiveType(typeId: 2)
class Collection extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final DateTime createdAt;

  @HiveField(3)
  final List<int>? thumbnailBytes;

  Collection({
    required this.id,
    required this.name,
    DateTime? createdAt,
    this.thumbnailBytes,
  }) : createdAt = createdAt ?? DateTime.now();
}
