import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlassCollectionCard extends StatelessWidget {
  final String title;
  final List<int>? thumbnailBytes;

  const GlassCollectionCard({
    required this.title,
    this.thumbnailBytes,
    super.key,
  });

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

  @override
  Widget build(BuildContext context) {
    final bottomColor = _bottomColorFor(title);
    final textColor = _textColorFor(bottomColor);
    final bytes = thumbnailBytes;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
        child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withValues(
              alpha: 0.08,
            ),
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
              child: SizedBox(
                width: double.infinity,
                child: bytes != null && bytes.isNotEmpty
                    ? Image.memory(
                        Uint8List.fromList(bytes),
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      )
                    : Image.asset(
                        'assets/images/stacked_books.jpg',
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                color: bottomColor,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                        height: 1.2,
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
