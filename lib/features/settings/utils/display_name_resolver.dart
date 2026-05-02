import '../../auth/data/models/user_profile.dart';
import '../data/models/app_settings.dart';

class DisplayNameResolver {
  const DisplayNameResolver._();

  static const fallback = 'Scholar';

  static String resolve({
    required AppSettings settings,
    required UserProfile? currentUser,
  }) {
    final accountName = _clean(currentUser?.displayName);
    final localName = _clean(settings.displayName);
    final emailName = _nameFromEmail(currentUser?.email);

    if (accountName != null) {
      if (localName == null || _isPlaceholder(localName)) {
        return accountName;
      }

      return localName;
    }

    return localName ?? emailName ?? fallback;
  }

  static bool isUsable(String? value) => _clean(value) != null;

  static bool isPlaceholder(String? value) {
    final cleaned = _clean(value);
    return cleaned == null || _isPlaceholder(cleaned);
  }

  static String? normalize(String? value) => _clean(value);

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static bool _isPlaceholder(String value) {
    return value.toLowerCase() == fallback.toLowerCase();
  }

  static String? _nameFromEmail(String? email) {
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty || !trimmed.contains('@')) {
      return null;
    }

    final prefix = trimmed.split('@').first.trim();
    if (prefix.isEmpty) {
      return null;
    }

    return prefix;
  }
}
