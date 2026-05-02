import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/note_model.dart';

class NoteReaderScreen extends StatelessWidget {
  final Note note;

  const NoteReaderScreen({super.key, required this.note});

  String _basename(String path) {
    final parts = path.split(RegExp(r'[\\\\/]'));
    return parts.isNotEmpty ? parts.last : path;
  }

  String _extension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  String _storeQuery(String ext) {
    switch (ext) {
      case 'pdf':
        return 'PDF reader';
      case 'ppt':
      case 'pptx':
        return 'PPT viewer';
      case 'doc':
      case 'docx':
        return 'DOC reader';
      case 'txt':
        return 'text reader';
      default:
        return 'file viewer';
    }
  }

  Future<bool> _openStoreSearch(String query) async {
    final encoded = Uri.encodeComponent(query);
    if (defaultTargetPlatform == TargetPlatform.android) {
      final marketUri = Uri.parse("market://search?q=$encoded&c=apps");
      if (await launchUrl(marketUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
      final webUri = Uri.parse(
        "https://play.google.com/store/search?q=$encoded&c=apps",
      );
      return launchUrl(webUri, mode: LaunchMode.externalApplication);
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final uri = Uri.parse("https://apps.apple.com/us/search?term=$encoded");
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return false;
  }

  Future<void> _openExternal(BuildContext context, String path) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Opening local files isn’t supported on web."),
        ),
      );
      return;
    }

    final result = await OpenFilex.open(path);
    if (result.type == ResultType.done) return;

    final noApp =
        result.type == ResultType.noAppToOpen ||
        result.message.toLowerCase().contains('no app');
    if (noApp) {
      final query = _storeQuery(_extension(path));
      final opened = await _openStoreSearch(query);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No app found to open this file.")),
        );
      }
      return;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  void _openAttachment(BuildContext context, String path) {
    _openExternal(context, path);
  }

  @override
  Widget build(BuildContext context) {
    final hasFiles = note.attachments.isNotEmpty;
    final topContentInset = AppTheme.contentTopInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(note.title), centerTitle: true),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topContentInset, 16, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.10),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.20),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: hasFiles
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Documents",
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              for (final path in note.attachments)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface.withValues(
                                          alpha: 0.16,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.insert_drive_file,
                                          color: Theme.of(context).colorScheme.onSurface,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            _basename(path),
                                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        TextButton(
                                          onPressed: () =>
                                              _openAttachment(context, path),
                                          child: const Text("Open"),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : Text(
                            note.content.isEmpty
                                ? "No file attached."
                                : note.content,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontSize: 16, height: 1.5),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
