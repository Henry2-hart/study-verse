import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _remoteConfig;
  bool _initialized = false;

  static const _defaults = <String, Object>{
    'update_check_enabled': true,
    'latest_version': '',
    'latest_build_number': 0,
    'min_supported_version': '',
    'min_supported_build_number': 0,
    'force_update': false,
    'update_url': '',
    'android_update_url': '',
    'ios_update_url': '',
    'update_title': '',
    'update_message': '',
    'update_release_notes': '',
    'optional_update_cooldown_hours': 24,
  };

  Future<void> init({
    Duration fetchTimeout = const Duration(seconds: 8),
    Duration minimumFetchInterval = const Duration(hours: 6),
    bool forceRefresh = false,
  }) async {
    if (_initialized && !forceRefresh) {
      return;
    }

    await _remoteConfig.setDefaults(_defaults);
    await _remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: fetchTimeout,
        minimumFetchInterval: forceRefresh ? Duration.zero : minimumFetchInterval,
      ),
    );

    try {
      await _remoteConfig.fetchAndActivate();
    } catch (_) {
      // Defaults keep the app usable when config is temporarily unavailable.
    }

    _initialized = true;
  }

  AppUpdateRemoteConfig get appUpdateConfig {
    return AppUpdateRemoteConfig(
      enabled: _remoteConfig.getBool('update_check_enabled'),
      latestVersion: _remoteConfig.getString('latest_version').trim(),
      latestBuildNumber: _remoteConfig.getInt('latest_build_number'),
      minSupportedVersion: _remoteConfig
          .getString('min_supported_version')
          .trim(),
      minSupportedBuildNumber: _remoteConfig.getInt(
        'min_supported_build_number',
      ),
      forceUpdate: _remoteConfig.getBool('force_update'),
      updateUrl: _platformUpdateUrl,
      title: _remoteConfig.getString('update_title').trim(),
      message: _remoteConfig.getString('update_message').trim(),
      releaseNotes: _remoteConfig.getString('update_release_notes').trim(),
      optionalUpdateCooldown: Duration(
        hours: _remoteConfig
            .getInt('optional_update_cooldown_hours')
            .clamp(1, 24 * 14)
            .toInt(),
      ),
    );
  }

  String get _platformUpdateUrl {
    final platformUrl = switch (defaultTargetPlatform) {
      TargetPlatform.android => _remoteConfig.getString('android_update_url'),
      TargetPlatform.iOS => _remoteConfig.getString('ios_update_url'),
      _ => '',
    };

    if (platformUrl.trim().isNotEmpty) {
      return platformUrl.trim();
    }

    return _remoteConfig.getString('update_url').trim();
  }

  @Deprecated('Use appUpdateConfig.latestVersion instead.')
  String getLatestVersion() => appUpdateConfig.latestVersion;

  @Deprecated('Use appUpdateConfig.minSupportedVersion instead.')
  String getMinSupportedVersion() => appUpdateConfig.minSupportedVersion;

  @Deprecated('Use appUpdateConfig.forceUpdate instead.')
  bool isForceUpdate() => appUpdateConfig.forceUpdate;

  @Deprecated('Use appUpdateConfig.updateUrl instead.')
  String getUpdateUrl() => appUpdateConfig.updateUrl;
}

@immutable
class AppUpdateRemoteConfig {
  const AppUpdateRemoteConfig({
    required this.enabled,
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minSupportedVersion,
    required this.minSupportedBuildNumber,
    required this.forceUpdate,
    required this.updateUrl,
    required this.title,
    required this.message,
    required this.releaseNotes,
    required this.optionalUpdateCooldown,
  });

  final bool enabled;
  final String latestVersion;
  final int latestBuildNumber;
  final String minSupportedVersion;
  final int minSupportedBuildNumber;
  final bool forceUpdate;
  final String updateUrl;
  final String title;
  final String message;
  final String releaseNotes;
  final Duration optionalUpdateCooldown;
}
