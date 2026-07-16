import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ActivityLogService {
  static ActivityLogService? _instance;
  static ActivityLogService get instance {
    _instance ??= ActivityLogService._();
    return _instance!;
  }
  ActivityLogService._();

  final _firestore = FirebaseFirestore.instance;

  Future<void> log(String action, {Map<String, dynamic>? metadata}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _firestore.collection('activity_logs').add({
        'uid': uid,
        'action': action,
        'timestamp': FieldValue.serverTimestamp(),
        if (metadata != null) ...metadata,
      });
    } catch (e) {
      debugPrint('ActivityLog error: $e');
    }
  }

  Future<void> logLogin() => log('login');

  Future<void> logScan({required String disease, required bool rejected}) =>
      log('scan', metadata: {'disease': disease, 'rejected': rejected});

  Future<void> logChatQuery({required String query}) =>
      log('chat_query', metadata: {'query': query.length > 200 ? '${query.substring(0, 200)}...' : query});

  Future<void> logProfileUpdate() => log('profile_update');
}
