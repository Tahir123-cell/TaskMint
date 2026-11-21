import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract final class FirebaseAuthService {
  static bool _initialized = false;
  static Future<void>? _googleInitFuture;

  static bool get isReady => _initialized;

  static User? get currentUser =>
      _initialized ? FirebaseAuth.instance.currentUser : null;

  static Stream<User?> authStateChanges() {
    if (!_initialized) return Stream<User?>.value(null);
    return FirebaseAuth.instance.authStateChanges();
  }

  /// Safely initializes Firebase using google-services.json on Android
  /// without blocking offline mode or Web/Desktop previews.
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _initialized = true;
    } catch (e) {
      _initialized = false;
      debugPrint('Firebase init skipped: $e');
    }
  }

  static Future<void> _ensureGoogleInitialized() {
    return _googleInitFuture ??= GoogleSignIn.instance.initialize();
  }

  static void _requireReady() {
    if (!_initialized) {
      throw StateError(
        'Firebase is not initialized on this platform. Run on Android APK to use cloud login.',
      );
    }
  }

  static Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _requireReady();
    return FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<UserCredential> createAccountWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _requireReady();
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final trimmedName = (displayName ?? '').trim();
    if (trimmedName.isNotEmpty && cred.user != null) {
      await cred.user!.updateDisplayName(trimmedName);
      await cred.user!.reload();
    }
    return cred;
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    _requireReady();
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  }

  /// Opens native Google account chooser and signs into Firebase Auth.
  /// Returns null if the user cancels the popup.
  static Future<UserCredential?> signInWithGoogle() async {
    _requireReady();
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final googleAuth = account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-id-token',
          message: 'Google Sign-In did not return an ID token.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  static Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }

  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No account found with this email. Tap "Create account" below.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please try again.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'email-already-in-use':
          return 'An account already exists with this email. Try signing in instead.';
        case 'weak-password':
          return 'Password is too weak. Use at least 8 characters with a number.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a minute and try again.';
        case 'network-request-failed':
          return 'No internet connection. Connect to Wi-Fi/data or continue in Guest Mode.';
        case 'operation-not-allowed':
          return 'Enable this sign-in method in Firebase Console → Authentication.';
        default:
          return error.message ?? 'Authentication failed (${error.code}).';
      }
    }
    if (error is GoogleSignInException) {
      return 'Google Sign-In failed (${error.code.name}). Check SHA-1 fingerprint in Firebase.';
    }
    if (error is StateError) {
      return error.message;
    }
    return 'Something went wrong. Please check your internet and try again.';
  }
}