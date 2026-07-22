import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../features/auth/models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Email/Password Registration
  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String username,
    required String phone,
    required String language,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user!;
    final appUser = AppUser(
      uid: user.uid,
      fullName: fullName,
      username: username,
      email: email,
      phone: phone,
      language: language,
      createdAt: DateTime.now(),
    );

    await Hive.box<String>('prefs').put('last_uid', user.uid);
    debugPrint('Auth user created: ${user.uid}');

    try {
      await _firestore.collection('users').doc(user.uid).set(appUser.toFirestore());
      debugPrint('Firestore profile written for ${user.uid}');
    } catch (e) {
      debugPrint('Firestore write failed: $e — retrying...');
      await Future.delayed(const Duration(seconds: 2));
      await _firestore.collection('users').doc(user.uid).set(appUser.toFirestore());
      debugPrint('Firestore retry succeeded for ${user.uid}');
    }

    return appUser;
  }

  // Email/Password Login
  Future<User> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    // Check suspension from cache — non-fatal if offline (Firestore returns cached data)
    try {
      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.cache));
      if (doc.exists && (doc.data()?['suspended'] == true)) {
        await _auth.signOut();
        throw Exception('Your account has been suspended. Contact support.');
      }
    } catch (e) {
      if (e is Exception && e.toString().contains('suspended')) rethrow;
    }
    // Save UID for offline session restoration
    await Hive.box<String>('prefs').put('last_uid', user.uid);
    return user;
  }

  // Phone OTP — send code
  Future<void> sendPhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Phone verification failed');
      },
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  // Phone OTP — verify code
  Future<User> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final result = await _auth.signInWithCredential(credential);
    return result.user!;
  }

  // Get user profile from Firestore
  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  // Check if user profile exists (for phone auth users who may not have profile yet)
  Future<bool> hasUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.exists;
  }

  // Create profile for phone auth users
  Future<AppUser> createUserProfile({
    required String uid,
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String language,
  }) async {
    final appUser = AppUser(
      uid: uid,
      fullName: fullName,
      username: username,
      email: email,
      phone: phone,
      language: language,
      createdAt: DateTime.now(),
    );
    await _firestore.collection('users').doc(uid).set(appUser.toFirestore());
    return appUser;
  }

  Future<void> updatePhotoUrl(String uid, String photoUrl) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .update({'photoUrl': photoUrl});
  }

  Future<void> changePassword(String newPassword) async {
    await _auth.currentUser!.updatePassword(newPassword);
  }

  Future<void> logout() async {
    await _auth.signOut();
    await Hive.box<String>('prefs').delete('last_uid');
  }
}
