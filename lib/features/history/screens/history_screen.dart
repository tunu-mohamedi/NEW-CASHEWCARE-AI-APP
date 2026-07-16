import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../backend/scan_storage_service.dart';
import '../../../backend/share_service.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../leaf_ai/models/scan_record.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final scans = ScanStorageService.instance.getUserScans(uid);

    return Scaffold(
      appBar: AppBar(
        title: Text('history'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFFC8780A),
              onRefresh: () async => setState(() {}),
              child: scans.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: EmptyState(
                            icon: Icons.document_scanner_outlined,
                            iconColor: Colors.green.shade700,
                            title: 'no_scans_yet'.tr(),
                            subtitle: 'no_scans_hint'.tr(),
                            ctaLabel: 'leaf_analyzer'.tr(),
                            ctaIcon: Icons.camera_alt_rounded,
                            onCta: () => context.go('/analyzer'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: scans.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _ScanTile(scan: scans[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  final ScanRecord scan;
  const _ScanTile({required this.scan});

  Color get _cardColor {
    if (scan.rejected) return Colors.red.shade50;
    if (scan.disease == 'healthy') return Colors.green.shade50;
    return Colors.orange.shade50;
  }

  Color get _iconColor {
    if (scan.rejected) return Colors.red;
    if (scan.disease == 'healthy') return Colors.green;
    return Colors.orange;
  }

  IconData get _icon {
    if (scan.rejected) return Icons.error_outline;
    if (scan.disease == 'healthy') return Icons.check_circle_outline;
    return Icons.warning_amber_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd MMM yyyy, HH:mm').format(scan.createdAt);

    return Card(
      color: _cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: scan.localImagePath.isNotEmpty &&
                      File(scan.localImagePath).existsSync()
                  ? Image.file(
                      File(scan.localImagePath),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 64,
                      height: 64,
                      color: Colors.grey.shade200,
                      child: Icon(Icons.eco,
                          color: Colors.grey.shade400, size: 32),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(_icon, color: _iconColor, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          scan.rejected
                              ? 'no_valid_leaf'.tr().split('.').first
                              : (scan.disease ?? '').toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _iconColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (!scan.rejected && scan.confidence != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${'confidence'.tr()}: ${(scan.confidence! * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(dateStr,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  scan.synced
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_off_outlined,
                  size: 16,
                  color: scan.synced ? Colors.green : Colors.orange,
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => ShareService.instance.shareScanRecord(scan),
                  child: Icon(Icons.share_outlined,
                      size: 16, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
