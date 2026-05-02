import 'package:go_router/go_router.dart';

import '../core/services/storage_service.dart';
import '../features/about/presentation/screens/about_screen.dart';
import '../features/auth/presentation/screens/check_email_screen.dart';
import '../features/auth/presentation/screens/reset_password_screen.dart';
import '../features/auth/presentation/screens/sign_in_screen.dart';
import '../features/auth/presentation/screens/sign_up_screen.dart';
import '../features/collections/presentation/screens/collections_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/focus/presentation/screens/focus_screen.dart';
import '../features/legal/presentation/screens/user_agreement_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/settings/presentation/screens/profile_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/startup/presentation/screens/splash_screen.dart';
import '../features/timetable/presentation/screens/timetable_screen.dart';

final GoRouter router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final path = state.uri.path;
    final isStartupRoute =
        path == '/' || path == '/onboarding' || path == '/agreement';

    if (path == '/') {
      return null;
    }

    final onboardingSeen = LocalStorage.isOnboardingSeen();
    if (!onboardingSeen) {
      return path == '/onboarding' ? null : '/onboarding';
    }

    final agreementAccepted = LocalStorage.isUserAgreementAccepted();
    if (!agreementAccepted) {
      return path == '/agreement' ? null : '/agreement';
    }

    if (isStartupRoute) {
      return '/dashboard';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/agreement',
      builder: (context, state) => const UserAgreementScreen(),
    ),
    GoRoute(
      path: '/sign-in',
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/sign-up',
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: '/check-email',
      builder: (context, state) => const CheckEmailScreen(),
    ),
    GoRoute(
      path: '/reset-password',
      builder: (context, state) => ResetPasswordScreen(
        oobCode: state.uri.queryParameters['oobCode'],
      ),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/collections',
      builder: (context, state) => const CollectionsScreen(),
    ),
    GoRoute(
      path: '/focus',
      builder: (context, state) => const FocusScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/about',
      builder: (context, state) => const AboutScreen(),
    ),
    GoRoute(
      path: '/timetable',
      builder: (context, state) => const TimetableScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
  ],
);
