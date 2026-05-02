import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../data/models/note_model.dart';
import 'package:uuid/uuid.dart';

final notesProvider = StateNotifierProvider<NotesNotifier, List<Note>>((ref) {
  return NotesNotifier();
});

class NotesNotifier extends StateNotifier<List<Note>> {
  late Box<Note> _box;

  NotesNotifier() : super([]) {
    _box = Hive.box<Note>('notesBox');
    state = _box.values.toList();
  }

  void addNote({
    required String collectionId,
    required String title,
    String content = '',
    List<String> attachments = const [],
  }) {
    final note = Note(
      id: const Uuid().v4(),
      collectionId: collectionId,
      title: title,
      content: content,
      attachments: attachments,
    );
    _box.put(note.id, note);
    state = [...state, note];
  }

  void addFileNote({
    required String collectionId,
    required String filePath,
    required String title,
  }) {
    addNote(
      collectionId: collectionId,
      title: title,
      content: '',
      attachments: [filePath],
    );
  }

  void updateNote(Note note) {
    _box.put(note.id, note);
    state = [
      for (final n in state)
        if (n.id == note.id) note else n,
    ];
  }

  void deleteNote(String id) {
    _box.delete(id);
    state = state.where((n) => n.id != id).toList();
  }

  void deleteNotesForCollection(String collectionId) {
    final idsToDelete = state
        .where((note) => note.collectionId == collectionId)
        .map((note) => note.id)
        .toList();

    for (final id in idsToDelete) {
      _box.delete(id);
    }

    state = state.where((note) => note.collectionId != collectionId).toList();
  }

  List<Note> getNotesForCollection(String collectionId) =>
      state.where((n) => n.collectionId == collectionId).toList();

  List<Note> searchNotes(String query, String collectionId) => state
      .where(
        (n) =>
            n.collectionId == collectionId &&
            (n.title.toLowerCase().contains(query.toLowerCase()) ||
                n.content.toLowerCase().contains(query.toLowerCase())),
      )
      .toList();
}
