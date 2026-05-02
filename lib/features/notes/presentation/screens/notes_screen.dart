import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/note_model.dart';
import '../../providers/notes_provider.dart';
import '../widgets/glass_file_card.dart';
import 'note_reader_screen.dart';

class NotesScreen extends ConsumerWidget {
  final String collectionId;
  final String collectionName;

  const NotesScreen({
    super.key,
    required this.collectionId,
    required this.collectionName,
  });

  void _openNoteReader(BuildContext context, Note note) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteReaderScreen(note: note)),
    );
  }

  Future<void> _addNote(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: ['pdf', 'ppt', 'pptx', 'doc', 'docx', 'txt'],
    );

    if (result == null) return;

    var added = 0;
    for (final file in result.files) {
      final path = file.path;
      if (path == null || path.isEmpty) {
        continue;
      }

      ref
          .read(notesProvider.notifier)
          .addFileNote(
            collectionId: collectionId,
            filePath: path,
            title: file.name,
          );
      added++;
    }

    if (added == 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not access file paths. Try on Android/iOS or Windows.',
          ),
        ),
      );
    }
  }

  Future<void> _showNoteActions(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).canvasColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(
                  Icons.remove_circle_outline,
                  color: Theme.of(sheetContext).colorScheme.onSurface,
                ),
                title: Text(
                  'Remove from collection',
                  style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: Theme.of(sheetContext).colorScheme.onSurface),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ref.read(notesProvider.notifier).deleteNote(note.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${note.title} removed')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref
        .watch(notesProvider)
        .where((n) => n.collectionId == collectionId)
        .toList();
    final topContentInset = AppTheme.contentTopInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(collectionName), centerTitle: true),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, topContentInset, 12, 12),
            child: notes.isEmpty
                ? Center(
                    child: Text(
                      'No notes yet',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                        fontSize: 16,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: notes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.15,
                        ),
                    itemBuilder: (context, index) {
                      final note = notes[index];

                      return GestureDetector(
                        onTap: () => _openNoteReader(context, note),
                        onLongPress: () => _showNoteActions(context, ref, note),
                        child: GlassFileCard(
                          title: note.title,
                          filePath: note.attachments.isNotEmpty
                              ? note.attachments.first
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addNote(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}
