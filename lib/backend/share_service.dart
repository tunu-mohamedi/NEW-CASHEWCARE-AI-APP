import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../features/leaf_ai/models/leaf_result.dart';
import '../features/leaf_ai/models/scan_record.dart';

class ShareService {
  ShareService._();
  static final instance = ShareService._();

  Future<void> shareResult(LeafResult result, String? imagePath) async {
    final text = _fromResult(result);
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        File(imagePath).existsSync()) {
      await Share.shareXFiles(
        [XFile(imagePath)],
        text: text,
        subject: 'CashewCare AI Scan Result',
      );
    } else {
      await Share.share(text, subject: 'CashewCare AI Scan Result');
    }
  }

  Future<void> shareScanRecord(ScanRecord scan) async {
    final text = _fromRecord(scan);
    if (scan.localImagePath.isNotEmpty &&
        File(scan.localImagePath).existsSync()) {
      await Share.shareXFiles(
        [XFile(scan.localImagePath)],
        text: text,
        subject: 'CashewCare AI Scan Result',
      );
    } else {
      await Share.share(text, subject: 'CashewCare AI Scan Result');
    }
  }

  // ── builders ──────────────────────────────────────────────────────────────

  String _fromResult(LeafResult r) {
    final sb = StringBuffer();
    sb.writeln('🌿 CashewCare AI — Scan Result');
    sb.writeln('──────────────────────────────');
    if (r.rejected) {
      sb.writeln('No valid cashew leaf detected.');
    } else {
      sb.writeln('Disease: ${(r.disease ?? '').toUpperCase()}');
      if (r.confidence != null) {
        sb.writeln(
            'Confidence: ${(r.confidence! * 100).toStringAsFixed(1)}%');
      }
      _appendFields(sb, r.cause, r.pesticide, r.management, r.disclaimer);
    }
    _footer(sb);
    return sb.toString();
  }

  String _fromRecord(ScanRecord s) {
    final sb = StringBuffer();
    sb.writeln('🌿 CashewCare AI — Scan Result');
    sb.writeln('──────────────────────────────');
    if (s.rejected) {
      sb.writeln('No valid cashew leaf detected.');
    } else {
      sb.writeln('Disease: ${(s.disease ?? '').toUpperCase()}');
      if (s.confidence != null) {
        sb.writeln(
            'Confidence: ${(s.confidence! * 100).toStringAsFixed(1)}%');
      }
      _appendFields(sb, s.cause, s.pesticide, s.management, s.disclaimer);
    }
    _footer(sb);
    return sb.toString();
  }

  void _appendFields(StringBuffer sb, String? cause, String? pesticide,
      String? management, String? disclaimer) {
    if (cause != null && cause.isNotEmpty) {
      sb.writeln('\nCause:\n$cause');
    }
    if (pesticide != null && pesticide.isNotEmpty) {
      sb.writeln('\nRecommended Pesticide:\n$pesticide');
    }
    if (management != null && management.isNotEmpty) {
      sb.writeln('\nFarm Management:\n$management');
    }
    if (disclaimer != null && disclaimer.isNotEmpty) {
      sb.writeln('\n⚠️ $disclaimer');
    }
  }

  void _footer(StringBuffer sb) {
    sb.writeln('──────────────────────────────');
    sb.writeln('Shared via CashewCare AI');
  }
}
