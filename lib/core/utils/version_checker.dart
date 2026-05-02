class VersionChecker {
  static int compare(String v1, String v2) {
    final a = _ParsedVersion.parse(v1);
    final b = _ParsedVersion.parse(v2);
    final length = a.segments.length > b.segments.length
        ? a.segments.length
        : b.segments.length;

    for (var i = 0; i < length; i++) {
      final left = i < a.segments.length ? a.segments[i] : 0;
      final right = i < b.segments.length ? b.segments[i] : 0;
      if (left > right) return 1;
      if (left < right) return -1;
    }

    if (a.buildNumber != null && b.buildNumber != null) {
      if (a.buildNumber! > b.buildNumber!) return 1;
      if (a.buildNumber! < b.buildNumber!) return -1;
    }

    return 0;
  }

  static bool isConfigured(String value) {
    return _ParsedVersion.parse(value).segments.isNotEmpty;
  }
}

class _ParsedVersion {
  const _ParsedVersion({
    required this.segments,
    required this.buildNumber,
  });

  final List<int> segments;
  final int? buildNumber;

  static _ParsedVersion parse(String raw) {
    final value = raw.trim();
    if (value.isEmpty) {
      return const _ParsedVersion(segments: [], buildNumber: null);
    }

    final withoutPreRelease = value.split('-').first;
    final parts = withoutPreRelease.split('+');
    final core = parts.first;
    final buildNumber = parts.length > 1 ? int.tryParse(parts[1]) : null;
    final segments = <int>[];
    for (final part in core.split('.')) {
      final digits = _leadingDigits(part);
      if (digits.isEmpty) {
        break;
      }
      segments.add(int.parse(digits));
    }

    return _ParsedVersion(
      segments: segments,
      buildNumber: buildNumber,
    );
  }

  static String _leadingDigits(String value) {
    final match = RegExp(r'^\d+').firstMatch(value.trim());
    return match?.group(0) ?? '';
  }
}
