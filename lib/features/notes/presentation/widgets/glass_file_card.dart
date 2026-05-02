import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfx/pdfx.dart';

class GlassFileCard extends StatelessWidget {
  const GlassFileCard({
    super.key,
    required this.title,
    required this.filePath,
  });

  final String title;
  final String? filePath;

  static const List<Color> _bottomPalette = [
    Color(0xFFB8860B), // deep golden yellow
    Color(0xFF1F3C88), // royal blue
    Color(0xFF2D6A4F), // deep green
    Color(0xFF6A1B9A), // deep purple
    Color(0xFF8D4A2F), // warm brown
    Color(0xFF0F4C5C), // teal
  ];

  Color _bottomColorFor(String key) {
    final index = key.hashCode.abs() % _bottomPalette.length;
    return _bottomPalette[index];
  }

  Color _textColorFor(Color background) {
    return background.computeLuminance() > 0.55
        ? const Color(0xFF1A1208)
        : Colors.white;
  }

  String _extension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final bottomColor = _bottomColorFor(title);
    final textColor = _textColorFor(bottomColor);

    final path = filePath ?? '';
    final ext = path.isEmpty ? '' : _extension(path);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
        child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).shadowColor.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _FilePreview(
                    filePath: filePath,
                    extension: ext,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Theme.of(
                            context,
                          ).shadowColor.withValues(alpha: 0.08),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  if (ext.isNotEmpty)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: _ExtensionPill(ext: ext),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                color: bottomColor,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                        height: 1.15,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExtensionPill extends StatelessWidget {
  const _ExtensionPill({required this.ext});

  final String ext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).shadowColor.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        ext.toUpperCase(),
        style: GoogleFonts.spaceGrotesk(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _FilePreview extends StatelessWidget {
  const _FilePreview({
    required this.filePath,
    required this.extension,
  });

  final String? filePath;
  final String extension;

  @override
  Widget build(BuildContext context) {
    final path = filePath;
    if (path == null || path.isEmpty) {
      return const _PreviewPlaceholder();
    }

    if (extension == 'pdf') {
      return _PdfFirstPagePreview(filePath: path);
    }

    return _PreviewPlaceholder(
      icon: _iconForExtension(extension),
    );
  }

  static IconData _iconForExtension(String ext) {
    switch (ext) {
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'txt':
        return Icons.notes_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }
}

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder({
    this.icon = Icons.insert_drive_file_rounded,
  });

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Icon(
          icon,
          size: 40,
          color: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _PdfFirstPagePreview extends StatelessWidget {
  const _PdfFirstPagePreview({required this.filePath});

  final String filePath;

  static final Map<String, Future<Uint8List?>> _cache = {};
  static Future<void> _queue = Future.value();

  static Future<T> _enqueue<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static Future<Uint8List?> _renderFirstPage(String path) async {
    final document = await PdfDocument.openFile(path);
    try {
      final page = await document.getPage(1);
      try {
        const targetWidth = 600.0;
        final targetHeight = targetWidth * (page.height / page.width);

        final image = await page.render(
          width: targetWidth,
          height: targetHeight,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
          quality: 80,
        );

        return image?.bytes;
      } finally {
        await page.close();
      }
    } finally {
      await document.close();
    }
  }

  static Future<Uint8List?> _load(String path) {
    return _cache.putIfAbsent(
      path,
      () => _enqueue(() => _renderFirstPage(path)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _load(filePath),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return const _PreviewPlaceholder(icon: Icons.picture_as_pdf_rounded);
        }

        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        );
      },
    );
  }
}
