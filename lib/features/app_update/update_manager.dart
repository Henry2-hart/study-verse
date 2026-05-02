import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/constants/app_storage_keys.dart';
import '../../core/services/remote_config_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/version_checker.dart';

enum UpdateStatus {
  upToDate,
  optionalUpdate,
  forceUpdate,
}

@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.status,
    required this.currentVersion,
    required this.currentBuildNumber,
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minSupportedVersion,
    required this.minSupportedBuildNumber,
    required this.updateUrl,
    required this.title,
    required this.message,
    required this.releaseNotes,
    required this.checkedAt,
    this.wasSuppressed = false,
  });

  factory AppUpdateInfo.upToDate({
    required String currentVersion,
    required int currentBuildNumber,
    required DateTime checkedAt,
    bool wasSuppressed = false,
  }) {
    return AppUpdateInfo(
      status: UpdateStatus.upToDate,
      currentVersion: currentVersion,
      currentBuildNumber: currentBuildNumber,
      latestVersion: '',
      latestBuildNumber: 0,
      minSupportedVersion: '',
      minSupportedBuildNumber: 0,
      updateUrl: '',
      title: '',
      message: '',
      releaseNotes: '',
      checkedAt: checkedAt,
      wasSuppressed: wasSuppressed,
    );
  }

  final UpdateStatus status;
  final String currentVersion;
  final int currentBuildNumber;
  final String latestVersion;
  final int latestBuildNumber;
  final String minSupportedVersion;
  final int minSupportedBuildNumber;
  final String updateUrl;
  final String title;
  final String message;
  final String releaseNotes;
  final DateTime checkedAt;
  final bool wasSuppressed;

  bool get isRequired => status == UpdateStatus.forceUpdate;
  bool get isOptional => status == UpdateStatus.optionalUpdate;
  bool get canDismiss => isOptional;

  String get targetVersionLabel {
    if (latestVersion.isNotEmpty && latestBuildNumber > 0) {
      return '$latestVersion+$latestBuildNumber';
    }
    if (latestVersion.isNotEmpty) {
      return latestVersion;
    }
    if (latestBuildNumber > 0) {
      return 'build $latestBuildNumber';
    }
    return 'the latest version';
  }

  Uri? get updateUri {
    if (updateUrl.isEmpty) {
      return null;
    }
    return Uri.tryParse(updateUrl);
  }

  AppUpdateInfo copyWith({
    UpdateStatus? status,
    bool? wasSuppressed,
  }) {
    return AppUpdateInfo(
      status: status ?? this.status,
      currentVersion: currentVersion,
      currentBuildNumber: currentBuildNumber,
      latestVersion: latestVersion,
      latestBuildNumber: latestBuildNumber,
      minSupportedVersion: minSupportedVersion,
      minSupportedBuildNumber: minSupportedBuildNumber,
      updateUrl: updateUrl,
      title: title,
      message: message,
      releaseNotes: releaseNotes,
      checkedAt: checkedAt,
      wasSuppressed: wasSuppressed ?? this.wasSuppressed,
    );
  }
}

class UpdateManager {
  UpdateManager(
    this.remoteConfig, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RemoteConfigService remoteConfig;
  final DateTime Function() _now;

  Future<AppUpdateInfo> checkForUpdate({
    bool ignoreDismissedOptional = false,
    bool forceRefresh = false,
  }) async {
    await remoteConfig.init(forceRefresh: forceRefresh);

    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;
    final currentBuildNumber = int.tryParse(packageInfo.buildNumber) ?? 0;
    final checkedAt = _now();
    final config = remoteConfig.appUpdateConfig;

    if (!config.enabled) {
      return AppUpdateInfo.upToDate(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
        checkedAt: checkedAt,
      );
    }

    final belowMinimumVersion =
        VersionChecker.isConfigured(config.minSupportedVersion) &&
        VersionChecker.compare(currentVersion, config.minSupportedVersion) < 0;
    final belowMinimumBuild =
        config.minSupportedBuildNumber > 0 &&
        currentBuildNumber > 0 &&
        currentBuildNumber < config.minSupportedBuildNumber;
    final behindLatestVersion =
        VersionChecker.isConfigured(config.latestVersion) &&
        VersionChecker.compare(currentVersion, config.latestVersion) < 0;
    final behindLatestBuild =
        config.latestBuildNumber > 0 &&
        currentBuildNumber > 0 &&
        currentBuildNumber < config.latestBuildNumber;

    final isBelowMinimum = belowMinimumVersion || belowMinimumBuild;
    final isBehindLatest = behindLatestVersion || behindLatestBuild;

    final status = isBelowMinimum || (config.forceUpdate && isBehindLatest)
        ? UpdateStatus.forceUpdate
        : isBehindLatest
            ? UpdateStatus.optionalUpdate
            : UpdateStatus.upToDate;

    final info = AppUpdateInfo(
      status: status,
      currentVersion: currentVersion,
      currentBuildNumber: currentBuildNumber,
      latestVersion: config.latestVersion,
      latestBuildNumber: config.latestBuildNumber,
      minSupportedVersion: config.minSupportedVersion,
      minSupportedBuildNumber: config.minSupportedBuildNumber,
      updateUrl: config.updateUrl,
      title: config.title,
      message: config.message,
      releaseNotes: config.releaseNotes,
      checkedAt: checkedAt,
    );

    if (info.isOptional &&
        !ignoreDismissedOptional &&
        _isOptionalUpdateDismissed(info, config.optionalUpdateCooldown)) {
      return info.copyWith(
        status: UpdateStatus.upToDate,
        wasSuppressed: true,
      );
    }

    return info;
  }

  Future<void> dismissOptionalUpdate(AppUpdateInfo info) async {
    if (!info.isOptional) {
      return;
    }

    await LocalStorage.setValue(
      AppStorageKeys.updateDismissedVersion,
      info.targetVersionLabel,
    );
    await LocalStorage.setValue(
      AppStorageKeys.updateDismissedAt,
      _now().toIso8601String(),
    );
  }

  bool _isOptionalUpdateDismissed(
    AppUpdateInfo info,
    Duration cooldown,
  ) {
    final dismissedVersion = LocalStorage.getValue(
      AppStorageKeys.updateDismissedVersion,
    );
    if (dismissedVersion != info.targetVersionLabel) {
      return false;
    }

    final dismissedAtRaw = LocalStorage.getValue(
      AppStorageKeys.updateDismissedAt,
    );
    if (dismissedAtRaw is! String) {
      return false;
    }

    final dismissedAt = DateTime.tryParse(dismissedAtRaw);
    if (dismissedAt == null) {
      return false;
    }

    return _now().difference(dismissedAt) < cooldown;
  }
}
