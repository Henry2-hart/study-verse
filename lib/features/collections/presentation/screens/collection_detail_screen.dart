import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../notes/providers/notes_provider.dart';

class CollectionDetailScreen extends ConsumerWidget {
  final String collectionId;
  final String title;

  const CollectionDetailScreen({
    super.key,
    required this.collectionId,
    required this.title,
  });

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
            "Could not access file paths. Try on Android/iOS or Windows.",
          ),
        ),
      );
    }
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
      appBar: AppBar(title: Text(title)),

      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,

        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topContentInset, 16, 16),
            child: notes.isEmpty
                ? Center(
                    child: Text(
                      "No notes yet",
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: notes.length,
                    itemBuilder: (context, index) {
                      final note = notes[index];

                      return _GlassNoteCard(
                        note: note,
                        onDelete: () {
                          ref.read(notesProvider.notifier).deleteNote(note.id);
                        },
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

class _GlassNoteCard extends StatelessWidget {
  final dynamic note;
  final VoidCallback onDelete;

  const _GlassNoteCard({required this.note, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    String basename(String path) {
      final parts = path.split(RegExp(r'[\\\\/]'));
      return parts.isNotEmpty ? parts.last : path;
    }

    final hasFiles =
        note.attachments != null && (note.attachments as List).isNotEmpty;
    final preview = hasFiles
        ? basename((note.attachments as List).first.toString())
        : (note.content?.toString() ?? "");
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(25),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withAlpha(50)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasFiles ? "File: $preview" : preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                Align(
                  alignment: Alignment.bottomRight,
                  child: IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
