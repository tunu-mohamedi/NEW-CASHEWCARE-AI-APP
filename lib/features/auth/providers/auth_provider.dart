import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../backend/auth_service.dart';
import '../models/app_user.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

// Real-time stream — auto-updates dashboard whenever profile changes anywhere
final userProfileProvider = StreamProvider.family<AppUser?, String>((ref, uid) {
  if (uid.isEmpty) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromFirestore(doc) : null);
});

// Flat role stream — used by router guard and dashboard admin card.
// Follows the logged-in user's uid automatically so the router never needs
// to be recreated when the profile changes.
final userRoleStreamProvider = StreamProvider<String>((ref) {
  final authState = ref.watch(authStateProvider);
  final uid = authState.valueOrNull?.uid ?? '';
  if (uid.isEmpty) return Stream.value('');
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => (doc.data()?['role'] as String?) ?? 'farmer');
});
