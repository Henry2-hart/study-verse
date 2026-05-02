import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user_profile.dart';
import '../../data/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

/// Auth state notifier
final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateStream;
});

/// Current user provider
final currentUserProvider = Provider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  final authRepository = ref.watch(authRepositoryProvider);
  return authState.valueOrNull ?? authRepository.currentUser;
});

/// Auth loading state
final authLoadingProvider = StateProvider<bool>((ref) => false);

/// Sign in provider
final signInProvider =
    FutureProvider.family<UserProfile, ({String email, String password})>(
  (ref, params) async {
    final authRepository = ref.watch(authRepositoryProvider);
    return authRepository.signIn(
      email: params.email,
      password: params.password,
    );
  },
);

/// Sign up provider
final signUpProvider = FutureProvider.family<UserProfile,
    ({String email, String password, String displayName})>((ref, params) async {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.signUp(
    email: params.email,
    password: params.password,
    displayName: params.displayName,
  );
});

/// Google sign in provider
final googleSignInProvider = FutureProvider<UserProfile>((ref) async {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.signInWithGoogle();
});

/// Sign out provider
final signOutProvider = FutureProvider<void>((ref) async {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.signOut();
});
