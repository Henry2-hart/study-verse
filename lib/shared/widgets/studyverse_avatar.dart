import 'dart:typed_data';

import 'package:flutter/material.dart';

class StudyVerseAvatar extends StatelessWidget {
  const StudyVerseAvatar({
    super.key,
    required this.radius,
    this.avatarBytes,
    this.label,
    this.backgroundColor,
  });

  final double radius;
  final List<int>? avatarBytes;
  final String? label;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final initials = _initialsFor(label);
    final bytes = avatarBytes;

    final bg =
        backgroundColor ??
        Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.12);
    final textColor = Theme.of(context).colorScheme.onSurface;

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: bytes != null && bytes.isNotEmpty
          ? MemoryImage(Uint8List.fromList(bytes))
          : null,
      child: bytes != null && bytes.isNotEmpty
          ? null
          : initials == null
              ? Icon(Icons.person, size: radius, color: textColor)
              : Text(
                  initials,
                  style: TextStyle(
                    color: textColor,
                    fontSize: radius * 0.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
    );
  }

  String? _initialsFor(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final buffer = StringBuffer();

    for (final part in parts.take(2)) {
      buffer.write(part[0].toUpperCase());
    }

    final initials = buffer.toString();
    return initials.isEmpty ? null : initials;
  }
}
