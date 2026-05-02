import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../notes/presentation/screens/notes_screen.dart';
import '../../../notes/providers/notes_provider.dart';
import '../../data/models/collection_model.dart';
import '../../providers/collections_provider.dart';
import '../widgets/glass_collection_card.dart';

class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  Future<String?> _showCollectionNameDialog(
    BuildContext context, {
    required String title,
    required String actionLabel,
    String initialValue = '',
  }) async {
    final controller = TextEditingController(text: initialValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor:
            Theme.of(dialogContext).dialogTheme.backgroundColor ??
            Theme.of(dialogContext).colorScheme.surface,
        title: Text(title),
          content: TextField(
          controller: controller,
          style: TextStyle(color: Theme.of(dialogContext).colorScheme.onSurface),
          decoration: const InputDecoration(hintText: 'Enter collection name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) {
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    controller.dispose();
    return result;
  }

  Future<List<int>?> _pickImageBytes(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result == null) {
      return null;
    }

    final bytes = result.files.single.bytes;
    if (bytes == null || bytes.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load the selected image.')),
        );
      }
      return null;
    }

    return bytes.toList();
  }

  Future<void> _createCollection(BuildContext context, WidgetRef ref) async {
    final name = await _showCollectionNameDialog(
      context,
      title: 'New Collection',
      actionLabel: 'Create',
    );

    if (name == null || name.isEmpty) {
      return;
    }

    ref.read(collectionsProvider.notifier).addCollection(name);
  }

  Future<void> _renameCollection(
    BuildContext context,
    WidgetRef ref,
    Collection collection,
  ) async {
    final name = await _showCollectionNameDialog(
      context,
      title: 'Edit Collection Name',
      actionLabel: 'Save',
      initialValue: collection.name,
    );

    if (name == null || name.isEmpty || name == collection.name) {
      return;
    }

    ref
        .read(collectionsProvider.notifier)
        .renameCollection(collection.id, name);
  }

  Future<void> _changeCollectionThumbnail(
    BuildContext context,
    WidgetRef ref,
    Collection collection,
  ) async {
    final bytes = await _pickImageBytes(context);
    if (bytes == null) {
      return;
    }

    ref
        .read(collectionsProvider.notifier)
        .updateCollectionThumbnail(collection.id, bytes);
  }

  Future<void> _confirmDeleteCollection(
    BuildContext context,
    WidgetRef ref,
    Collection collection,
  ) async {
    final shouldDelete =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            title: const Text('Delete Collection'),
            content: Text(
              'Delete "${collection.name}" and remove all its documents?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDelete) {
      return;
    }

    ref.read(notesProvider.notifier).deleteNotesForCollection(collection.id);
    ref.read(collectionsProvider.notifier).deleteCollection(collection.id);

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${collection.name} deleted')));
    }
  }

  Future<void> _showCollectionActions(
    BuildContext context,
    WidgetRef ref,
    Collection collection,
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
                leading: Icon(Icons.edit, color: Theme.of(sheetContext).colorScheme.onSurface),
                title: Text(
                  'Edit name',
                  style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: Theme.of(sheetContext).colorScheme.onSurface),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _renameCollection(context, ref, collection);
                },
              ),
              ListTile(
                leading: Icon(Icons.image_outlined, color: Theme.of(sheetContext).colorScheme.onSurface),
                title: Text(
                  'Customize thumbnail',
                  style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: Theme.of(sheetContext).colorScheme.onSurface),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _changeCollectionThumbnail(context, ref, collection);
                },
              ),
              if (collection.thumbnailBytes != null &&
                  collection.thumbnailBytes!.isNotEmpty)
                ListTile(
                  leading: Icon(
                      Icons.hide_image_outlined,
                      color: Theme.of(sheetContext).colorScheme.onSurface,
                    ),
                    title: Text(
                      'Remove thumbnail',
                      style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: Theme.of(sheetContext).colorScheme.onSurface),
                    ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    ref
                        .read(collectionsProvider.notifier)
                        .updateCollectionThumbnail(collection.id, null);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Theme.of(sheetContext).colorScheme.onSurface),
                  title: Text(
                    'Delete collection',
                    style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: Theme.of(sheetContext).colorScheme.onSurface),
                  ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _confirmDeleteCollection(context, ref, collection);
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
    final collections = ref.watch(collectionsProvider);
    final topContentInset = AppTheme.contentTopInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Collections'), centerTitle: true),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topContentInset, 16, 16),
            child: collections.isEmpty
                ? Center(
                    child: Text(
                      'No collections yet',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: collections.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 1,
                        ),
                    itemBuilder: (context, index) {
                      final collection = collections[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NotesScreen(
                                collectionId: collection.id,
                                collectionName: collection.name,
                              ),
                            ),
                          );
                        },
                        onLongPress: () =>
                            _showCollectionActions(context, ref, collection),
                        child: GlassCollectionCard(
                          title: collection.name,
                          thumbnailBytes: collection.thumbnailBytes,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createCollection(context, ref),
        child: const Icon(Icons.create_new_folder),
      ),
    );
  }
}
