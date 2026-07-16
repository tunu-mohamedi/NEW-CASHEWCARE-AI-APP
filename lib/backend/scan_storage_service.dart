import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../features/leaf_ai/models/leaf_result.dart';
import '../features/leaf_ai/models/scan_record.dart';
import 'cloudinary_service.dart';

class ScanStorageService {
  static ScanStorageService? _instance;

  late Box<ScanRecord> _box;
  final _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();
  StreamSubscription? _connectivitySub;
  bool _syncing = false;

  ScanStorageService._();

  static ScanStorageService get instance {
    _instance ??= ScanStorageService._();
    return _instance!;
  }

  Future<void> initialize() async {
    _box = await Hive.openBox<ScanRecord>('scans');
    _startConnectivityListener();
  }

  void _startConnectivityListener() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final hasConnection = results.any((r) => r != ConnectivityResult.none);
      if (hasConnection) {
        syncPendingScans();
      }
    });
  }

  Future<ScanRecord> saveScan({
    required String uid,
    required String localImagePath,
    required LeafResult result,
  }) async {
    final record = ScanRecord(
      id: _uuid.v4(),
      uid: uid,
      localImagePath: localImagePath,
      disease: result.disease,
      confidence: result.confidence,
      rejected: result.rejected,
      cause: result.cause,
      pesticide: result.pesticide,
      management: result.management,
      disclaimer: result.disclaimer,
      synced: false,
      localOnly: true,
      createdAt: DateTime.now(),
    );

    await _box.put(record.id, record);
    await syncPendingScans();
    return record;
  }

  List<ScanRecord> getUserScans(String uid) {
    return _box.values.where((s) => s.uid == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> syncPendingScans() async {
    if (_syncing) return;
    _syncing = true;

    try {
      final pending = _box.values.where((s) => !s.synced).toList();
      for (final scan in pending) {
        try {
          String? imageUrl;
          if (File(scan.localImagePath).existsSync()) {
            imageUrl = await CloudinaryService.instance
                .uploadImage(scan.localImagePath);
          }

          scan.imageUrl = imageUrl;
          scan.synced = true;
          scan.localOnly = false;

          await _firestore
              .collection('scans')
              .doc(scan.id)
              .set(scan.toFirestore());

          await scan.save();

          debugPrint('Synced scan ${scan.id}');
        } catch (e) {
          debugPrint('Failed to sync scan ${scan.id}: $e');
        }
      }
    } finally {
      _syncing = false;
    }
  }

  int get pendingCount => _box.values.where((s) => !s.synced).length;

  void dispose() {
    _connectivitySub?.cancel();
    _instance = null;
  }
}
