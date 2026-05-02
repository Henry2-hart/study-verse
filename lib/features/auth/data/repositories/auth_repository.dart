import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';

import '../../services/auth_service.dart';
import '../../../../core/services/event_firestore_service.dart';
import '../../../../core/services/timetable_firestore_service.dart';
import '../../../events/data/models/event_model.dart';
import '../../../timetable/data/models/timetable_model.dart';
import '../models/user_profile.dart';

class AuthRepository {
  static final _instance = AuthRepository._();

  AuthRepository._();

  factory AuthRepository() => _instance;

  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Sign up with email and password
  Future<UserProfile> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final userProfile = await _authService.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName ?? 'User',
      );

      // Save user profile to Firestore
      await _firestore.collection('users').doc(userProfile.uid).set(
            userProfile.toMap(),
          );

      // Sync any local data (events / timetable) that was created while the user
      // was anonymous/local on the device.
      await _syncLocalDataToFirestore(userProfile.uid);

      return userProfile;
    } catch (e) {
      throw Exception('Sign up failed: ${_messageFromError(e)}');
    }
  }

  /// Sign in with email and password
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userProfile = await _authService.signInWithEmail(
        email: email,
        password: password,
      );

      // Verify user profile exists in Firestore
      final docSnapshot = await _firestore
          .collection('users')
          .doc(userProfile.uid)
          .get();

      if (!docSnapshot.exists) {
        // Create profile if it doesn't exist
        await _firestore.collection('users').doc(userProfile.uid).set(
              userProfile.toMap(),
            );
      } else {
        final data = docSnapshot.data() ?? {};
        final storedName = _stringOrNull(data['displayName']);
        final authName = _stringOrNull(userProfile.displayName);
        if (storedName != null &&
            (authName == null || storedName != authName)) {
          await _updateFirebaseAuthDisplayName(storedName);
        }
      }

      // Sync local events and timetable to Firestore for this user
      await _syncLocalDataToFirestore(userProfile.uid);

      return _profileFromFirestoreSnapshot(
        userProfile,
        await _firestore.collection('users').doc(userProfile.uid).get(),
      );
    } catch (e) {
      throw Exception('Sign in failed: ${_messageFromError(e)}');
    }
  }

  /// Sign in with Google
  Future<UserProfile> signInWithGoogle() async {
    try {
      final userProfile = await _authService.signInWithGoogle();
      final userDoc = _firestore.collection('users').doc(userProfile.uid);

      // Check if user profile exists in Firestore
      final docSnapshot = await userDoc.get();
      final existingData = docSnapshot.data() ?? {};
      final providerDisplayName = _stringOrNull(userProfile.displayName);
      final existingDisplayName = _stringOrNull(existingData['displayName']);
      final canonicalDisplayName =
          providerDisplayName ?? existingDisplayName ?? _nameFromEmail(userProfile.email);
      final providerPhotoUrl = _stringOrNull(userProfile.photoUrl);
      final existingPhotoUrl = _stringOrNull(existingData['photoUrl']);
      final canonicalPhotoUrl = providerPhotoUrl ?? existingPhotoUrl;

      if (!docSnapshot.exists) {
        // Create new profile for Google sign in
        await userDoc.set({
          'email': userProfile.email,
          'displayName': canonicalDisplayName,
          'photoUrl': canonicalPhotoUrl,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await userDoc.set({
          'email': userProfile.email,
          'displayName': canonicalDisplayName,
          'photoUrl': canonicalPhotoUrl,
        }, SetOptions(merge: true));
      }

      // Ensure Firebase Auth user profile has displayName set (some providers
      // may leave it empty). This makes it immediately available to the app UI.
      if (canonicalDisplayName != null) {
        await _updateFirebaseAuthDisplayName(canonicalDisplayName);
      }

      // Sync local events and timetable to Firestore for this user
      await _syncLocalDataToFirestore(userProfile.uid);

      // Re-read the Firestore document to ensure we return the canonical
      // profile (includes any displayName written to Firestore).
      try {
        final refreshedDoc = await userDoc.get();
        if (refreshedDoc.exists) {
          return _profileFromFirestoreSnapshot(userProfile, refreshedDoc);
        }
      } catch (_) {}

      return userProfile;
    } catch (e) {
      throw Exception('Google sign in failed: ${_messageFromError(e)}');
    }
  }

  Future<void> _syncLocalDataToFirestore(String userId) async {
    try {
      // Sync events
      if (Hive.isBoxOpen('events')) {
        final eventsBox = Hive.box('events');
        for (final value in eventsBox.values) {
          try {
            if (value is EventEntry) {
              await EventFirestoreService().addEvent(userId, value);
            }
          } catch (_) {}
        }
      }

      // Sync timetable
      if (Hive.isBoxOpen('timetable')) {
        final timetableBox = Hive.box('timetable');
        for (final value in timetableBox.values) {
          try {
            if (value is TimetableEntry) {
              await TimetableFirestoreService().addEntry(userId, value);
            }
          } catch (_) {}
        }
      }
    } catch (_) {
      // Best-effort sync: ignore errors here since Firestore will handle
      // retries when online and further writes from the app will merge.
    }
  }

  Future<void> updateDisplayName(String displayName) async {
    final normalized = displayName.trim();
    if (normalized.isEmpty) {
      throw Exception('Display name cannot be empty.');
    }

    final user = _authService.currentUser;
    if (user == null) {
      return;
    }

    try {
      await _updateFirebaseAuthDisplayName(normalized);
      await _firestore.collection('users').doc(user.uid).set({
        'email': user.email ?? '',
        'displayName': normalized,
        'photoUrl': user.photoURL,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update profile name: ${_messageFromError(e)}');
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _authService.signOut();
    } catch (e) {
      throw Exception('Sign out failed: ${_messageFromError(e)}');
    }
  }

  /// Resend email verification (uses sign-in briefly to access the user)
  Future<void> resendEmailVerification({
    required String email,
    required String password,
  }) async {
    try {
      await _authService.resendEmailVerification(email: email, password: password);
    } catch (e) {
      throw Exception('Resend verification failed: ${_messageFromError(e)}');
    }
  }

  /// Resend verification email using the currently signed-in Firebase user.
  Future<void> resendVerificationForCurrentUser() async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('No signed-in user available to resend verification.');
      }

      await user.sendEmailVerification();
    } catch (e) {
      throw Exception('Resend verification failed: ${_messageFromError(e)}');
    }
  }

  /// Get current user
  Future<UserProfile?> getCurrentUser() async {
    try {
      return await _authService.getCurrentUserProfile();
    } catch (e) {
      return null;
    }
  }

  UserProfile? get currentUser {
    final user = _authService.currentUser;
    if (user == null) {
      return null;
    }

    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isAdmin: false,
    );
  }

  /// Check if user is logged in
  bool get isLoggedIn => _authService.isLoggedIn;

  /// Get auth state stream
  Stream<UserProfile?> get authStateStream {
    return _authService.auth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;

      final docSnapshot =
          await _firestore.collection('users').doc(user.uid).get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data() ?? {};
        return UserProfile.fromMap(user.uid, {
          'email': data['email'] ?? user.email ?? '',
          'displayName': data['displayName'] ?? user.displayName,
          'photoUrl': data['photoUrl'] ?? user.photoURL,
          'isAdmin': data['isAdmin'] ?? false,
          'createdAt': data['createdAt'],
        });
      }

      return UserProfile(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName,
        photoUrl: user.photoURL,
        isAdmin: false,
      );
    });
  }

  /// Reset password
  Future<void> resetPassword({required String email}) async {
    try {
      await _authService.resetPassword(email: email);
    } catch (e) {
      throw Exception('Password reset failed: ${_messageFromError(e)}');
    }
  }

  String _messageFromError(Object error) {
    const exceptionPrefix = 'Exception: ';
    final message = error.toString();
    if (message.startsWith(exceptionPrefix)) {
      return message.substring(exceptionPrefix.length);
    }

    return message;
  }

  UserProfile _profileFromFirestoreSnapshot(
    UserProfile fallback,
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (!snapshot.exists) {
      return fallback;
    }

    final data = snapshot.data() ?? {};
    return UserProfile.fromMap(fallback.uid, {
      'email': data['email'] ?? fallback.email,
      'displayName': data['displayName'] ?? fallback.displayName,
      'photoUrl': data['photoUrl'] ?? fallback.photoUrl,
      'isAdmin': data['isAdmin'] ?? false,
      'createdAt': data['createdAt'],
    });
  }

  Future<void> _updateFirebaseAuthDisplayName(String displayName) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      return;
    }

    if (firebaseUser.displayName == displayName) {
      return;
    }

    await firebaseUser.updateDisplayName(displayName);
    await firebaseUser.reload();
  }

  String? _stringOrNull(Object? value) {
    if (value is! String) {
      return null;
    }

    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _nameFromEmail(String email) {
    final trimmed = email.trim();
    if (!trimmed.contains('@')) {
      return null;
    }

    final prefix = trimmed.split('@').first.trim();
    return prefix.isEmpty ? null : prefix;
  }
}
