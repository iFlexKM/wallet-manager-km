import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';

class AuthResult<T> {
  final bool success;
  final T? data;
  final bool isCancelled;
  final String? errorCode;
  final String? errorMessage;

  const AuthResult._({
    required this.success,
    this.data,
    this.isCancelled = false,
    this.errorCode,
    this.errorMessage,
  });

  factory AuthResult.ok([T? data]) => AuthResult._(success: true, data: data);

  factory AuthResult.cancelled() => const AuthResult._(
        success: false,
        isCancelled: true,
        errorCode: 'cancelled',
        errorMessage: 'Sign-in was cancelled.',
      );

  factory AuthResult.failure({
    String? code,
    required String message,
  }) =>
      AuthResult._(
        success: false,
        errorCode: code,
        errorMessage: message,
      );
}

class FirebaseAuthService {
  static final FirebaseAuthService instance = FirebaseAuthService._internal();
  FirebaseAuthService._internal();

  /// Whether Firebase was initialized cleanly at app startup.
  static bool isFirebaseReady = false;

  bool get _hasFirebaseApp {
    if (isFirebaseReady) return true;
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseAuth? get _auth {
    if (!_hasFirebaseApp) return null;
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
  );

  User? get currentUser => _auth?.currentUser;

  Stream<User?> get authStateChanges {
    final auth = _auth;
    if (auth == null) return Stream<User?>.value(null);
    return auth.authStateChanges();
  }

  /// Pure helper translating FirebaseAuthException / Google Sign-In errors
  /// into friendly, actionable UI messages (unit-tested).
  static AuthResult<T> mapError<T>(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return AuthResult.failure(
            code: error.code,
            message: 'Please enter a valid email address.',
          );
        case 'user-not-found':
          return AuthResult.failure(
            code: error.code,
            message: 'No account found with this email address.',
          );
        case 'wrong-password':
          return AuthResult.failure(
            code: error.code,
            message: 'Incorrect password. Please try again.',
          );
        case 'invalid-credential':
          return AuthResult.failure(
            code: error.code,
            message: 'Invalid email or password. Please check and try again.',
          );
        case 'email-already-in-use':
          return AuthResult.failure(
            code: error.code,
            message: 'An account already exists with this email. Try signing in instead.',
          );
        case 'weak-password':
          return AuthResult.failure(
            code: error.code,
            message: 'Password is too weak. Use at least 6 characters.',
          );
        case 'user-disabled':
          return AuthResult.failure(
            code: error.code,
            message: 'This account has been disabled.',
          );
        case 'too-many-requests':
          return AuthResult.failure(
            code: error.code,
            message: 'Too many attempts. Please wait a moment and try again.',
          );
        case 'network-request-failed':
          return AuthResult.failure(
            code: error.code,
            message: 'Network error. Check your internet connection and try again.',
          );
        case 'operation-not-allowed':
          return AuthResult.failure(
            code: error.code,
            message: 'This sign-in method is not enabled in Firebase Console yet.',
          );
        case 'account-exists-with-different-credential':
          return AuthResult.failure(
            code: error.code,
            message: 'An account already exists with this email using a different sign-in method.',
          );
        default:
          return AuthResult.failure(
            code: error.code,
            message: error.message ?? 'Authentication failed (${error.code}).',
          );
      }
    }

    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (error is PlatformException) {
      if (error.code == 'sign_in_canceled' || raw.contains('ApiException: 12501')) {
        return AuthResult.cancelled();
      }
      if (raw.contains('ApiException: 10') || lower.contains('developer_error')) {
        return AuthResult.failure(
          code: 'API_10',
          message:
              'Google Sign-In configuration error (ApiException: 10). Add your SHA-1 fingerprint to Firebase project wallet-manager-km for com.kamlesh.walletmanager and re-download google-services.json.',
        );
      }
      if (raw.contains('ApiException: 12500')) {
        return AuthResult.failure(
          code: 'API_12500',
          message:
              'Google Sign-In failed (ApiException: 12500). Check your Firebase OAuth consent screen and enabled Google provider.',
        );
      }
      if (error.code == 'network_error' || raw.contains('ApiException: 7')) {
        return AuthResult.failure(
          code: 'NETWORK',
          message: 'Network error while signing in with Google. Check your connection.',
        );
      }
      return AuthResult.failure(
        code: error.code,
        message: error.message ?? 'Sign-in failed (${error.code}).',
      );
    }

    if (error is SocketException || lower.contains('socketexception')) {
      return AuthResult.failure(
        code: 'NETWORK',
        message: 'No internet connection. You can continue offline anytime.',
      );
    }

    return AuthResult.failure(
      code: 'UNKNOWN',
      message: 'Authentication error: $raw',
    );
  }

  /// Pure form validators reused across Sign In, Sign Up, and Forgot Password screens.
  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your name.';
    if (trimmed.length < 2) return 'Name must be at least 2 characters.';
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your email address.';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) return 'Please enter a valid email address.';
    return null;
  }

  static String? validatePassword(String? value) {
    final val = value ?? '';
    if (val.isEmpty) return 'Please enter a password.';
    if (val.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  Future<AuthResult<User>> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return AuthResult.failure(
        code: 'FIREBASE_UNAVAILABLE',
        message: 'Firebase is not available right now. Please continue offline.',
      );
    }
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(name.trim());
        await user.reload();
        await setOfflineSkipped(false);
        return AuthResult.ok(auth.currentUser ?? user);
      }
      return AuthResult.failure(message: 'Could not create account. Please try again.');
    } catch (e) {
      debugPrint('Firebase signUp error: $e');
      return mapError<User>(e);
    }
  }

  Future<AuthResult<User>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      return AuthResult.failure(
        code: 'FIREBASE_UNAVAILABLE',
        message: 'Firebase is not available right now. Please continue offline.',
      );
    }
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await setOfflineSkipped(false);
        return AuthResult.ok(user);
      }
      return AuthResult.failure(message: 'Could not sign in. Please try again.');
    } catch (e) {
      debugPrint('Firebase signIn error: $e');
      return mapError<User>(e);
    }
  }

  Future<AuthResult<User>> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      return AuthResult.failure(
        code: 'FIREBASE_UNAVAILABLE',
        message: 'Firebase is not available right now. Please continue offline.',
      );
    }
    try {
      final googleAccount = await _googleSignIn.signIn();
      if (googleAccount == null) {
        return AuthResult.cancelled();
      }

      final googleAuth = await googleAccount.authentication;
      if (googleAuth.idToken == null && googleAuth.accessToken == null) {
        return AuthResult.failure(
          code: 'MISSING_ID_TOKEN',
          message:
              'Google Sign-In did not return an OAuth token. Ensure SHA-1 is added in Firebase Console and Google Sign-In is enabled.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) {
        await setOfflineSkipped(false);
        return AuthResult.ok(user);
      }
      return AuthResult.failure(message: 'Google sign-in failed. Please try again.');
    } catch (e) {
      debugPrint('Firebase Google Sign-In error: $e');
      return mapError<User>(e);
    }
  }

  Future<AuthResult<void>> sendPasswordResetEmail(String email) async {
    final auth = _auth;
    if (auth == null) {
      return AuthResult.failure(
        code: 'FIREBASE_UNAVAILABLE',
        message: 'Firebase is not available right now. Please try again later.',
      );
    }
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
      return AuthResult.ok();
    } catch (e) {
      debugPrint('Firebase reset password error: $e');
      return mapError<void>(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _auth?.signOut();
    } catch (e) {
      debugPrint('Firebase signOut error: $e');
    }
    try {
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      debugPrint('Google signOut error: $e');
    }
  }

  Future<bool> hasSkippedOffline() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefAuthSkippedOffline) ?? false;
  }

  Future<void> setOfflineSkipped(bool skipped) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefAuthSkippedOffline, skipped);
  }

  bool get isCurrentUserGoogleProvider {
    final user = currentUser;
    if (user == null) return false;
    return user.providerData.any((info) => info.providerId == 'google.com');
  }

  /// Deletes the currently signed-in Firebase user.
  /// Returns `errorCode == 'requires-recent-login'` if Firebase requires re-authentication.
  Future<AuthResult<void>> deleteCurrentAccount() async {
    final user = currentUser;
    if (user == null) {
      return AuthResult.ok();
    }
    try {
      await user.delete();
      await signOut();
      return AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return AuthResult.failure(
          code: 'requires-recent-login',
          message: 'For security, please re-authenticate before deleting your account.',
        );
      }
      return mapError<void>(e);
    } catch (e) {
      return mapError<void>(e);
    }
  }

  Future<AuthResult<void>> reauthenticateWithGoogle() async {
    final user = currentUser;
    if (user == null) return AuthResult.ok();
    try {
      final googleAccount = await _googleSignIn.signIn();
      if (googleAccount == null) {
        return AuthResult.cancelled();
      }
      final googleAuth = await googleAccount.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await user.reauthenticateWithCredential(credential);
      return AuthResult.ok();
    } catch (e) {
      return mapError<void>(e);
    }
  }

  Future<AuthResult<void>> reauthenticateWithPassword(String password) async {
    final user = currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      return AuthResult.failure(
        code: 'NO_EMAIL',
        message: 'No email found on this account for password verification.',
      );
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return AuthResult.ok();
    } catch (e) {
      return mapError<void>(e);
    }
  }
}
