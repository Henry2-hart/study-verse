import 'package:hive_flutter/hive_flutter.dart';

import '../constants/app_storage_keys.dart';

class LocalStorage {
  static const String _boxName = "app_box";
  static const int currentAgreementVersion = 1;

  static Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  static Future<void> setOnboardingSeen() async {
    final box = Hive.box(_boxName);
    await box.put(AppStorageKeys.onboardingSeen, true);
  }

  static bool isOnboardingSeen() {
    final box = Hive.box(_boxName);
    return box.get(AppStorageKeys.onboardingSeen, defaultValue: false) == true;
  }

  static Future<void> setUserAgreementAccepted({
    int version = currentAgreementVersion,
  }) async {
    final box = Hive.box(_boxName);
    await box.put(AppStorageKeys.userAgreementAccepted, true);
    await box.put(AppStorageKeys.userAgreementVersion, version);
    await box.put(
      AppStorageKeys.userAgreementAcceptedAt,
      DateTime.now().toIso8601String(),
    );
  }

  static bool isUserAgreementAccepted({
    int minimumVersion = currentAgreementVersion,
  }) {
    final box = Hive.box(_boxName);
    final accepted =
        box.get(AppStorageKeys.userAgreementAccepted, defaultValue: false) ==
        true;
    final rawVersion = box.get(
      AppStorageKeys.userAgreementVersion,
      defaultValue: 0,
    );
    final version = rawVersion is num ? rawVersion.toInt() : 0;
    return accepted && version >= minimumVersion;
  }

  static Future<void> setNotificationsPermissionRequested() async {
    final box = Hive.box(_boxName);
    await box.put(AppStorageKeys.notificationsPermissionRequested, true);
  }

  static Future<void> setValue(String key, dynamic value) async {
    final box = Hive.box(_boxName);
    await box.put(key, value);
  }

  static dynamic getValue(String key, {dynamic defaultValue}) {
    final box = Hive.box(_boxName);
    return box.get(key, defaultValue: defaultValue);
  }

  static Future<void> deleteValue(String key) async {
    final box = Hive.box(_boxName);
    await box.delete(key);
  }

  static bool isNotificationsPermissionRequested() {
    final box = Hive.box(_boxName);
    return box.get(
          AppStorageKeys.notificationsPermissionRequested,
          defaultValue: false,
        ) ==
        true;
  }
}
