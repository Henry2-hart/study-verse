import '../../features/app_update/update_manager.dart';
import '../services/storage_service.dart';

class StartupDecision {
  const StartupDecision({
    required this.destination,
    this.updateInfo,
  });

  final String destination;
  final AppUpdateInfo? updateInfo;

  bool get hasUpdatePrompt =>
      updateInfo?.isRequired == true || updateInfo?.isOptional == true;
}

class StartupCoordinator {
  const StartupCoordinator({required UpdateManager updateManager})
      : _updateManager = updateManager;

  final UpdateManager _updateManager;

  Future<StartupDecision> resolve({
    bool ignoreDismissedOptional = false,
    bool forceUpdateCheck = false,
  }) async {
    final destination = nextAppRoute();

    try {
      final updateInfo = await _updateManager.checkForUpdate(
        ignoreDismissedOptional: ignoreDismissedOptional,
        forceRefresh: forceUpdateCheck,
      );

      if (updateInfo.isRequired || updateInfo.isOptional) {
        return StartupDecision(
          destination: destination,
          updateInfo: updateInfo,
        );
      }
    } catch (_) {
      // Startup must not fail just because the update check could not complete.
    }

    return StartupDecision(destination: destination);
  }

  static String nextAppRoute() {
    if (!LocalStorage.isOnboardingSeen()) {
      return '/onboarding';
    }

    if (!LocalStorage.isUserAgreementAccepted()) {
      return '/agreement';
    }

    return '/dashboard';
  }
}
