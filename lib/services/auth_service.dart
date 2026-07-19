import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

/// All Firebase Auth operations for VieWArt
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _adminEmail = 'balilaon123@gmail.com';
  static final String _adminName = 'Marian Balila-on';
  static final String _adminPhone = '09461314475';
  static final String _adminAddress = 'Davao City';
  static final String _adminPassword = 'admin@123';


  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ── Get user document ──────────────────────────────────────────────────────
  Future<UserModel?> getUserModel(String uid) async {
    try {
      final doc =
          await _db.collection(AppConstants.usersCollection).doc(uid).get();
      return doc.exists ? UserModel.fromFirestore(doc) : null;
    } catch (_) {
      return null;
    }
  }

  // ── Register ───────────────────────────────────────────────────────────────
  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
    String? address,
  }) async {
    if (email.trim().toLowerCase() == _adminEmail.toLowerCase()) {
      throw FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'This email address is reserved.',
      );
    }
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user!.updateDisplayName(fullName);

    final model = UserModel(
      uid: cred.user!.uid,
      email: email.trim().toLowerCase(),
      fullName: fullName,
      role: role,
      phone: phone,
      address: address,
      createdAt: DateTime.now(),
    );
    await _db
        .collection(AppConstants.usersCollection)
        .doc(cred.user!.uid)
        .set(model.toFirestore());
    return model;
  }

  // ── Login ──────────────────────────────────────────────────────────────────
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPassword = password.trim();
    UserCredential cred;

    try {
      cred = await _auth.signInWithEmailAndPassword(
          email: normalizedEmail, password: normalizedPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' &&
          normalizedEmail == _adminEmail.toLowerCase() &&
          normalizedPassword == _adminPassword) {
        final created = await _auth.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: normalizedPassword,
        );
        await created.user?.updateDisplayName(_adminName);
        cred = created;
      } else {
        rethrow;
      }
    }

    final uid = cred.user!.uid;
    UserModel? model = await getUserModel(uid);

    if (model == null) {
      final isAdmin = normalizedEmail == _adminEmail.toLowerCase();
      model = UserModel(
        uid: uid,
        email: normalizedEmail,
        fullName: isAdmin ? _adminName : (cred.user!.displayName ?? 'User'),
        role: isAdmin ? AppConstants.roleAdmin : AppConstants.roleEnthusiast,
        phone: isAdmin ? _adminPhone : null,
        address: isAdmin ? _adminAddress : null,
        password: isAdmin ? normalizedPassword : null,
        createdAt: DateTime.now(),
      );
      await _db
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set(model.toFirestore());
    }
    return model;
  }

  // ── Forgot password ────────────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {
      // ignore storage cleanup failures and still sign out
    }
    await _auth.signOut();
  }

  // ── Update profile ─────────────────────────────────────────────────────────
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    final updateData = {
      ...data,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    await _db.collection(AppConstants.usersCollection).doc(uid).update(updateData);
    if (data.containsKey('fullName')) {
      await _auth.currentUser?.updateDisplayName(data['fullName'] as String);
    }
  }

  // ── Change password ────────────────────────────────────────────────────────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
        email: user.email!, password: currentPassword);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }
}
