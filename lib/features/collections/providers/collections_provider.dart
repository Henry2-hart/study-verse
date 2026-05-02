import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../data/models/collection_model.dart';
import 'package:uuid/uuid.dart';

final collectionsProvider =
    StateNotifierProvider<CollectionsNotifier, List<Collection>>((ref) {
      return CollectionsNotifier();
    });

class CollectionsNotifier extends StateNotifier<List<Collection>> {
  late Box<Collection> _box;

  CollectionsNotifier() : super([]) {
    _box = Hive.box<Collection>('collectionsBox');
    state = _box.values.toList();
  }

  void addCollection(String name, {List<int>? thumbnailBytes}) {
    final collection = Collection(
      id: const Uuid().v4(),
      name: name,
      thumbnailBytes: thumbnailBytes,
    );
    _box.put(collection.id, collection);
    state = [...state, collection];
  }

  void deleteCollection(String id) {
    _box.delete(id);
    state = state.where((c) => c.id != id).toList();
  }

  void renameCollection(String id, String newName) {
    final existing = _box.get(id);
    if (existing == null) {
      return;
    }

    final updated = Collection(
      id: existing.id,
      name: newName,
      createdAt: existing.createdAt,
      thumbnailBytes: existing.thumbnailBytes,
    );

    _box.put(id, updated);
    state = [
      for (final collection in state)
        if (collection.id == id) updated else collection,
    ];
  }

  void updateCollectionThumbnail(String id, List<int>? thumbnailBytes) {
    final existing = _box.get(id);
    if (existing == null) {
      return;
    }

    final updated = Collection(
      id: existing.id,
      name: existing.name,
      createdAt: existing.createdAt,
      thumbnailBytes: thumbnailBytes,
    );

    _box.put(id, updated);
    state = [
      for (final collection in state)
        if (collection.id == id) updated else collection,
    ];
  }
}
