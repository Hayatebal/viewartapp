import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Auth state + actions exposed to the widget tree via Provider
class AuthProvider extends ChangeNotifier {
  final AuthService _svc = AuthService();

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _error;
  bool _loading = false;

  AuthStatus get status => _status;
  UserModel? get userModel => _user;
  String? get errorMessage => _error;
  bool get isLoading => _loading;
  bool get isAdmin => _user?.role == 'admin';
  bool get isArtist => _user?.role == 'artist';
  bool get isEnthusiast => _user?.role == 'enthusiast';

  AuthProvider() {
    _svc.authStateChanges.listen(_onAuthChanged);
  }

  Future<void> _onAuthChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      notifyListeners();
      return;
    }

    _status = AuthStatus.unknown;
    notifyListeners();

    _user = await _svc.getUserModel(firebaseUser.uid);
    _status = _user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _error = null;
    try {
      _user = await _svc.login(
        email: email.trim(),
        password: password.trim(),
      );
      _status = AuthStatus.authenticated;
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
    String? address,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      _user = await _svc.register(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        phone: phone,
        address: address,
      );
      _status = AuthStatus.authenticated;
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _error = null;
    try {
      await _svc.sendPasswordResetEmail(email);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      _setLoading(false);
      return false;
    }
  }

Future<void> logout() async {
  print("Provider: logout() called");

  await _svc.logout();

  print("Provider: Firebase signed out");

  _user = null;
  _status = AuthStatus.unauthenticated;

  print("Provider: notifyListeners()");

  notifyListeners();
}

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    if (_user == null) return false;
    _setLoading(true);
    _error = null;
    try {
      final updated = _user!.copyWith(
        fullName: data['fullName'] as String?,
        photoUrl: data['photoUrl'] as String?,
        bio: data['bio'] as String?,
        phone: data['phone'] as String?,
        address: data['address'] as String?,
        artistStatement: data['artistStatement'] as String?,
        artStyles: data['artStyles'] as List<String>?,
        isActive: data['isActive'] as bool?,
        updatedAt: DateTime.now(),
      );
      await _svc.updateUserProfile(updated.uid, data);
      _user = updated;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      await _svc.changePassword(
          currentPassword: currentPassword, newPassword: newPassword);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      _setLoading(false);
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  String _mapError(String code) {
    const m = {
      'user-not-found': 'No account found with this email.',
      'wrong-password': 'Incorrect password.',
      'invalid-credential': 'Invalid email or password.',
      'email-already-in-use': 'An account already exists with this email.',
      'weak-password': 'Password must be at least 6 characters.',
      'invalid-email': 'Please enter a valid email address.',
      'too-many-requests': 'Too many attempts. Try again later.',
      'network-request-failed': 'No internet connection.',
      'user-disabled': 'This account has been disabled.',
    };
    return m[code] ?? 'An error occurred. Please try again.';
  }
}
