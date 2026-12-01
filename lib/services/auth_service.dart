import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import 'push_service.dart';
import 'report_service.dart';

/// Firebase Authentication + the signed-in user's `users/{uid}` profile.
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  User? get firebaseUser => _auth.currentUser;
  String get uid => _auth.currentUser!.uid;
  bool get signedIn => _auth.currentUser != null;

  /// Live profile of the signed-in user.
  Stream<AppUser> get currentUser =>
      _userDoc(uid).snapshots().where((d) => d.exists).map(AppUser.fromDoc);

  Future<AppUser> loadCurrentUser() async => AppUser.fromDoc(await _userDoc(uid).get());

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    await cred.user!.updateDisplayName(name.trim());
    final user = AppUser(
      userId: cred.user!.uid,
      name: name.trim(),
      email: email.trim(),
      createdAt: DateTime.now(),
    );
    await _userDoc(user.userId).set(user.toMap());
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> updateProfile({
    required String name,
    required String phone,
    required String program,
    required int semester,
  }) async {
    await _userDoc(uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'program': program,
      'semester': semester,
      'department': '$program · Semester $semester',
    });
    await _auth.currentUser!.updateDisplayName(name.trim());
  }

  Future<void> changePassword(String current, String next) async {
    final user = _auth.currentUser!;
    await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: current));
    await user.updatePassword(next);
  }

  Future<void> signOut() async {
    await PushService.instance.stop();
    await _auth.signOut();
  }

  /// Deletes the user's reports, profile and account.
  /// Throws [FirebaseAuthException] `requires-recent-login` if the session is old.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser!;
    final reports =
        await _db.collection('reports').where('userId', isEqualTo: user.uid).get();
    for (final r in reports.docs) {
      await ReportService.instance.delete(Report.fromDoc(r));
    }
    await _userDoc(user.uid).delete();
    await user.delete();
  }
}

/// Turns Firebase errors into short messages for the UI.
String friendlyError(Object e) {
  if (e is FirebaseAuthException) {
    return switch (e.code) {
      'invalid-email' => 'That email address looks invalid.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists for that email.',
      'weak-password' => 'Choose a stronger password (at least 6 characters).',
      'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' => 'No internet connection.',
      'requires-recent-login' => 'Please sign out and sign in again, then retry.',
      _ => e.message ?? 'Something went wrong (${e.code}).',
    };
  }
  if (e is FirebaseException) {
    return switch (e.code) {
      'permission-denied' => 'You don’t have permission to do that.',
      'unavailable' => 'Service unavailable. Check your connection.',
      _ => e.message ?? 'Something went wrong (${e.code}).',
    };
  }
  return 'Something went wrong. Please try again.';
}
