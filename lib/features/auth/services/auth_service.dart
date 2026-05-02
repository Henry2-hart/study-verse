import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../data/models/user_profile.dart';

class FirebaseAuthService {
  static const String _googleServerClientId =
      '541053777742-kus3tfica3kaoshhl4b6ript4m5dvn0i.apps.googleusercontent.com';
  static const String _googleIosClientId =
      '541053777742-9ir5n11tg3upsb2ottlmt2uqpes3l4m9.apps.googleusercontent.com';

  static final _instance = FirebaseAuthService._();

  // (No Dynamic Links configuration)

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  Future<void>? _googleSignInInitialization;

  FirebaseAuthService._();

  factory FirebaseAuthService() => _instance;

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Expose auth for stream access
  FirebaseAuth get auth => _auth;

  /// Check if user is logged in
  bool get isLoggedIn => _auth.currentUser != null;

  /// Get current user profile
  Future<UserProfile?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isAdmin: false,
    );
  }

  /// Sign up with email and password
  Future<UserProfile> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Update user profile
      await credential.user!.updateDisplayName(displayName.trim());
      // Send standard email verification (uses Firebase default handler).
      try {
        await credential.user!.sendEmailVerification();
      } catch (_) {}
      await credential.user!.reload();

      // Reload current user from the auth instance to ensure updated profile
      final updatedUser = _auth.currentUser;

      return _profileFromUser(updatedUser!);
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('Sign up failed: ${e.toString()}');
    }
  }

  /// Sign in with email and password
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Require email verification for password-based accounts.
      final user = credential.user!;
      if (!user.emailVerified) {
        // Send a verification email to the user to confirm ownership.
        try {
          await user.sendEmailVerification();
        } catch (_) {}

        // Sign out the unverified user to prevent access until they verify.
        try {
          await _auth.signOut();
        } catch (_) {}

        throw Exception(
            'Email not verified. A verification email has been sent to your inbox. Please verify your email before signing in.');
      }

      return _profileFromUser(user);
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('Sign in failed: ${e.toString()}');
    }
  }

  /// Sign in with Google
  Future<UserProfile> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        return _signInWithGoogleOnWeb();
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
        case TargetPlatform.iOS:
          return await _signInWithGoogleOnMobile();
        default:
          throw Exception(
            'Google Sign-In is currently supported in this app on Android, iOS, and web.',
          );
      }
    } on GoogleSignInException catch (e) {
      throw Exception(_handleGoogleSignInException(e));
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }

      if (e is String) {
        throw Exception(e);
      }

      throw Exception('Google sign in failed: ${e.toString()}');
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      if (_supportsNativeGoogleSignIn) {
        await _signOutFromGoogle();
      }
    } catch (e) {
      throw Exception('Sign out failed: ${e.toString()}');
    }
  }

  /// Reset password
  Future<void> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('Password reset failed: ${e.toString()}');
    }
  }

  /// Resend email verification by signing in briefly to access the user object.
  Future<void> resendEmailVerification({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user ?? _auth.currentUser;
      if (user == null) {
        throw Exception('Unable to locate user to send verification.');
      }

      if (user.emailVerified) {
        await _auth.signOut();
        throw Exception('Email is already verified.');
      }

      try {
        await user.sendEmailVerification();
      } catch (_) {}

      // Sign out after sending verification to avoid leaving an unverified
      // session open.
      try {
        await _auth.signOut();
      } catch (_) {}
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('Resend verification failed: ${e.toString()}');
    }
  }

  Future<UserProfile> _signInWithGoogleOnWeb() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');
    final userCredential = await _auth.signInWithPopup(provider);
    final user = userCredential.user;

    if (user == null) {
      throw Exception('Google sign in did not return a Firebase user.');
    }

    return _profileFromUser(user);
  }

  Future<UserProfile> _signInWithGoogleOnMobile() async {
    await _ensureGoogleSignInInitialized();

    final googleUser = await _googleSignIn.authenticate();
    final idToken = googleUser.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw Exception(
        'Google Sign-In did not return an ID token. Please confirm your Firebase OAuth client configuration.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user ?? _auth.currentUser;

    if (user == null) {
      throw Exception('Google sign in did not return a Firebase user.');
    }

    return _profileFromUser(
      user,
      fallbackDisplayName: googleUser.displayName,
      fallbackEmail: googleUser.email,
      fallbackPhotoUrl: googleUser.photoUrl,
    );
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    final initialization =
        _googleSignInInitialization ??= _googleSignIn.initialize(
          clientId: _googleClientIdForPlatform,
          serverClientId: _googleServerClientId,
        );

    try {
      await initialization;
    } catch (e) {
      _googleSignInInitialization = null;
      rethrow;
    }
  }

  Future<void> _signOutFromGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();
      await _googleSignIn.signOut();
    } catch (_) {
      // Keep Firebase sign-out successful even if there is no cached Google session.
    }
  }

  bool get _supportsNativeGoogleSignIn {
    if (kIsWeb) {
      return false;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
  }

  String? get _googleClientIdForPlatform {
    if (kIsWeb) {
      return null;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => _googleIosClientId,
      _ => null,
    };
  }

  UserProfile _profileFromUser(
    User user, {
    String? fallbackDisplayName,
    String? fallbackEmail,
    String? fallbackPhotoUrl,
  }) {
    return UserProfile(
      uid: user.uid,
      email: user.email ?? fallbackEmail ?? '',
      displayName: user.displayName ?? fallbackDisplayName,
      photoUrl: user.photoURL ?? fallbackPhotoUrl,
      isAdmin: false,
    );
  }

  String _handleGoogleSignInException(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Google sign in was canceled.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Google sign in was interrupted. Please try again.';
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google Sign-In is not fully configured for this build. Please verify your Firebase app setup and OAuth client IDs.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google Sign-In is not available right now on this device.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'Google sign in ran into an account mismatch. Please try again.';
      case GoogleSignInExceptionCode.unknownError:
        return e.description == null || e.description!.isEmpty
            ? 'Google sign in failed.'
            : 'Google sign in failed: ${e.description}';
    }
  }

  /// Handle Firebase Auth Exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided for that user.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email using a different sign-in method.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts were made. Please wait a bit and try again.';
      default:
        return 'Authentication error: ${e.message}';
    }
  }
}
