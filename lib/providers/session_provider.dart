import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';
import '../services/db.dart';

class AuthFailure implements Exception {
  final String message;
  AuthFailure(this.message);
  @override
  String toString() => message;
}

/// Holds the logged-in user (farmer or owner) for the whole app.
/// Screens rebuild automatically when it changes (Provider).
class SessionProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Web client ID from Firebase:
  // Authentication > Sign-in method > Google > Web SDK configuration.
  static const _webClientId =
      '552005632629-kc3kektk8l31buq8j2tcml0ciqfgukca.apps.googleusercontent.com';

  AppUser? _user;
  bool _initializing = true;

  AppUser? get user => _user;
  bool get initializing => _initializing;

  SessionProvider() {
    _restore();
  }

  /// Keeps the user logged in between app launches.
  Future<void> _restore() async {
    try {
      final firebaseUser = await _auth.authStateChanges().first;
      if (firebaseUser != null) {
        _user = await Db.getUser(firebaseUser.uid);
        if (_user == null) await _auth.signOut();
      }
    } catch (_) {
      _user = null;
    }
    _initializing = false;
    notifyListeners();
  }

  /// One login for everyone. The app opens the farmer or owner side
  /// based on the role saved in the user's profile.
  /// [role] is optional: pass it only to restrict a screen to one side.
  Future<void> signIn({
    required String email,
    required String password,
    String? role,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      final profile = await Db.getUser(cred.user!.uid);
      if (profile == null) {
        await _auth.signOut();
        throw AuthFailure('No GoHarvest profile found for this account.');
      }
      if (role != null && profile.role != role) {
        await _auth.signOut();
        throw AuthFailure(role == UserRole.owner
            ? 'This is a farmer account. Please use the farmer log in.'
            : 'This is a harvester owner account. Please use the owner log in.');
      }
      _user = profile;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }
  }

  /// Google login. A first-time Google user gets a FARMER profile.
  /// Returns false if the user closed the Google account picker.
  Future<bool> signInWithGoogle() async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        cred = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final googleSignIn = GoogleSignIn(serverClientId: _webClientId);
        await googleSignIn.signOut(); // always show the account picker
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) return false; // picker closed
        final googleAuth = await googleUser.authentication;
        cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        ));
      }

      final fbUser = cred.user!;
      var profile = await Db.getUser(fbUser.uid);
      if (profile == null) {
        profile = AppUser(
          uid: fbUser.uid,
          fullName: fbUser.displayName ?? '',
          email: fbUser.email ?? '',
          role: UserRole.farmer, // Google sign-up is always a farmer
        );
        await Db.saveUser(profile);
      }
      _user = profile;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure('Google sign-in failed. Please try again.');
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String municipality = '',
    String barangay = '',
    String mobile = '',
  }) async {
    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final profile = AppUser(
        uid: cred.user!.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        role: role,
        municipality: municipality,
        barangay: barangay,
        mobile: mobile.replaceAll(RegExp(r'[\s-]'), ''),
      );
      await Db.saveUser(profile);
      await cred.user!.updateDisplayName(profile.fullName);
      _user = profile;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    } catch (e) {
      // Profile could not be saved: remove the half-made login.
      await cred?.user?.delete();
      rethrow;
    }
  }

  /// Saves the farmer's location (municipality + barangay).
  /// Farmers can only rent harvesters in their own municipality.
  Future<void> updateLocation({
    required String municipality,
    required String barangay,
  }) async {
    final u = _user;
    if (u == null) return;
    await Db.users.doc(u.uid).update({
      'municipality': municipality,
      'barangay': barangay,
    });
    _user = AppUser(
      uid: u.uid,
      fullName: u.fullName,
      email: u.email,
      role: u.role,
      municipality: municipality,
      barangay: barangay,
      mobile: u.mobile,
    );
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn(serverClientId: _webClientId).signOut();
      } catch (_) {}
    }
    _user = null;
    notifyListeners();
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Enter a valid email.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Email or password is incorrect. Try again or reset your password.';
      case 'email-already-in-use':
        return 'This email is already registered. Log in instead.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Contact the GoHarvest admin.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your signal and try again.';
      case 'account-exists-with-different-credential':
        return 'This email already has an account. Log in with your email and password.';
    }
    return e.message ?? 'Something went wrong. Please try again.';
  }
}