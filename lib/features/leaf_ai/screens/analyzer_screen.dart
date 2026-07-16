import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../backend/activity_log_service.dart';
import '../../../backend/scan_storage_service.dart';
import '../../../backend/share_service.dart';
import '../../../backend/pdf_report_service.dart';
import '../../feedback/services/feedback_service.dart';
import '../leaf_analyzer_service.dart';
import '../models/leaf_result.dart';

class AnalyzerScreen extends StatefulWidget {
  const AnalyzerScreen({super.key});

  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen>
    with SingleTickerProviderStateMixin {
  final _analyzer = LeafAnalyzerService.instance;
  final _picker = ImagePicker();

  LeafResult? _result;
  String? _imagePath;
  bool _loading = false;
  bool _savedOffline = false;
  bool _syncedToCloud = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, maxWidth: 1024);
    if (picked == null) return;

    setState(() {
      _loading = true;
      _imagePath = picked.path;
      _result = null;
      _savedOffline = false;
      _syncedToCloud = false;
    });

    try {
      final result = await _analyzer.analyzeImage(picked.path);
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      final record = await ScanStorageService.instance.saveScan(
        uid: uid,
        localImagePath: picked.path,
        result: result,
      );

      unawaited(ActivityLogService.instance.logScan(
        disease: result.disease ?? 'unknown',
        rejected: result.rejected,
      ));

      setState(() {
        _result = result;
        _loading = false;
        _savedOffline = true;
        _syncedToCloud = record.synced;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _reset() {
    setState(() {
      _result = null;
      _imagePath = null;
      _savedOffline = false;
      _syncedToCloud = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_result != null) {
      return _ResultView(
        result: _result!,
        imagePath: _imagePath,
        savedOffline: _savedOffline,
        syncedToCloud: _syncedToCloud,
        onScanAgain: _reset,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F0),
      body: Column(
        children: [
          // Gradient header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 28),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => context.go('/dashboard'),
                    ),
                    const SizedBox(width: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'leaf_analyzer'.tr(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'AI-Powered Disease Detection',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: _loading ? _buildLoading() : _buildScanner(),
          ),
        ],
      ),
    );
  }

  Widget _buildScanner() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),

          // Animated scan zone
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (context, child) => Transform.scale(
              scale: _pulseAnim.value,
              child: child,
            ),
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2E7D32).withValues(alpha: 0.2),
                    blurRadius: 30,
                    spreadRadius: 10,
                  ),
                ],
                border: Border.all(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                  width: 3,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      size: 64,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Scan a Leaf',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Tip card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    color: Color(0xFFFFA000), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'For best results, take a clear photo of a single cashew leaf in good lighting.',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade700, height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Buttons
          _ActionButton(
            icon: Icons.camera_alt_rounded,
            label: 'take_photo'.tr(),
            gradient: const [Color(0xFF2E7D32), Color(0xFF66BB6A)],
            onTap: () => _pickAndAnalyze(ImageSource.camera),
          ),
          const SizedBox(height: 14),
          _OutlineButton(
            icon: Icons.photo_library_rounded,
            label: 'upload_gallery'.tr(),
            onTap: () => _pickAndAnalyze(ImageSource.gallery),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.file(
                    File(_imagePath!),
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    height: 240,
                    width: double.infinity,
                    color: Colors.black.withValues(alpha: 0.35),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 56,
                        height: 56,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'analyzing'.tr(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Running AI analysis...',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          LinearProgressIndicator(
            backgroundColor: Colors.grey.shade200,
            color: const Color(0xFF2E7D32),
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OutlineButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.5), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF2E7D32), size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF2E7D32),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Result View ────────────────────────────────────────────────────────────

class _ResultView extends StatefulWidget {
  final LeafResult result;
  final String? imagePath;
  final bool savedOffline;
  final bool syncedToCloud;
  final VoidCallback onScanAgain;

  const _ResultView({
    required this.result,
    this.imagePath,
    this.savedOffline = false,
    this.syncedToCloud = false,
    required this.onScanAgain,
  });

  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  bool _feedbackSubmitted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F0),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: widget.imagePath != null ? 260 : 0,
            pinned: true,
            backgroundColor: const Color(0xFF1B5E20),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: widget.onScanAgain,
            ),
            title: Text('result'.tr(),
                style: const TextStyle(color: Colors.white)),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined, color: Colors.white),
                tooltip: 'share_result'.tr(),
                onPressed: () => ShareService.instance
                    .shareResult(widget.result, widget.imagePath),
              ),
              IconButton(
                icon: const Icon(Icons.picture_as_pdf_outlined,
                    color: Colors.white),
                tooltip: 'PDF',
                onPressed: () => PdfReportService.instance
                    .shareReport(widget.result, widget.imagePath),
              ),
            ],
            flexibleSpace: widget.imagePath != null
                ? FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(widget.imagePath!), fit: BoxFit.cover),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.5),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 16,
                          left: 16,
                          child: _DiseaseBadge(result: widget.result),
                        ),
                      ],
                    ),
                  )
                : null,
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (widget.savedOffline)
                  _SyncBanner(synced: widget.syncedToCloud),
                const SizedBox(height: 12),
                widget.result.rejected
                    ? _RejectedCard(result: widget.result)
                    : _DetectedBody(result: widget.result),
                const SizedBox(height: 16),
                _GradientButton(
                  icon: Icons.camera_alt_rounded,
                  label: 'scan_again'.tr(),
                  onTap: widget.onScanAgain,
                ),
                // Feature 3: feedback (only for non-rejected, actual diagnoses)
                if (!widget.result.rejected) ...[
                  const SizedBox(height: 16),
                  _FeedbackSection(
                    result: widget.result,
                    imagePath: widget.imagePath,
                    submitted: _feedbackSubmitted,
                    onSubmitted: () => setState(() => _feedbackSubmitted = true),
                  ),
                ],
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiseaseBadge extends StatelessWidget {
  final LeafResult result;
  const _DiseaseBadge({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result.rejected) {
      return result.qualityFailed
          ? _Badge(
              label: 'QUALITY ISSUE',
              color: Colors.orange.shade700,
              icon: Icons.camera_enhance_outlined)
          : _Badge(label: 'Invalid Leaf', color: Colors.red.shade700);
    }
    if (result.lowConfidence) {
      return _Badge(
        label: 'low_confidence'.tr(),
        color: Colors.yellow.shade700,
        icon: Icons.help_outline_rounded,
      );
    }
    if (result.disease == 'healthy') {
      return _Badge(
          label: 'HEALTHY',
          color: Colors.green.shade700,
          icon: Icons.check_circle);
    }
    return _Badge(
      label: (result.disease ?? '').toUpperCase(),
      color: Colors.orange.shade800,
      icon: Icons.warning_amber,
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const _Badge({required this.label, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8)
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
        ],
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  final bool synced;
  const _SyncBanner({required this.synced});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: synced ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: synced ? Colors.green.shade300 : Colors.orange.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(
            synced ? Icons.cloud_done : Icons.cloud_off,
            color: synced ? Colors.green.shade700 : Colors.orange.shade700,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              synced ? 'scan_synced_cloud'.tr() : 'scan_saved_offline'.tr(),
              style: TextStyle(
                fontSize: 13,
                color: synced ? Colors.green.shade700 : Colors.orange.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectedCard extends StatelessWidget {
  final LeafResult result;
  const _RejectedCard({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result.qualityFailed) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.orange.shade300),
          boxShadow: [
            BoxShadow(
                color: Colors.orange.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.orange.shade50, shape: BoxShape.circle),
              child: Icon(Icons.camera_enhance_outlined,
                  color: Colors.orange.shade600, size: 48),
            ),
            const SizedBox(height: 16),
            Text(
              (result.qualityMessageKey ?? 'image_too_blurry').tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, color: Colors.orange.shade800, height: 1.5),
            ),
            const SizedBox(height: 12),
            const _ModelFooter(),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.red.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.error_outline_rounded,
                color: Colors.red.shade400, size: 48),
          ),
          const SizedBox(height: 16),
          Text(
            'no_valid_leaf'.tr(),
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 15, color: Colors.red.shade700, height: 1.5),
          ),
          const SizedBox(height: 12),
          const _ModelFooter(),
        ],
      ),
    );
  }
}

class _DetectedBody extends StatelessWidget {
  final LeafResult result;
  const _DetectedBody({required this.result});

  bool get _isHealthy => result.disease == 'healthy';

  @override
  Widget build(BuildContext context) {
    final isSw = context.locale.languageCode == 'sw';
    final cause =
        isSw ? (result.causeSw ?? result.cause ?? '') : (result.cause ?? '');
    final pesticide = isSw
        ? (result.pesticideSw ?? result.pesticide ?? '')
        : (result.pesticide ?? '');
    final management = isSw
        ? (result.managementSw ?? result.management ?? '')
        : (result.management ?? '');

    return Column(
      children: [
        _ConfidenceCard(result: result),
        const SizedBox(height: 12),
        if (result.lowConfidence) ...[
          const _LowConfidenceWarning(),
          const SizedBox(height: 12),
        ],
        if (!_isHealthy) ...[
          _InfoCard(
            icon: Icons.bug_report_rounded,
            title: 'cause'.tr(),
            content: cause,
            iconColor: Colors.brown.shade600,
            borderColor: Colors.brown.shade200,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.science_rounded,
            title: 'pesticide'.tr(),
            content: pesticide,
            iconColor: Colors.orange.shade700,
            borderColor: Colors.orange.shade200,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.agriculture_rounded,
            title: 'farm_management'.tr(),
            content: management,
            iconColor: Colors.blue.shade700,
            borderColor: Colors.blue.shade200,
          ),
          const SizedBox(height: 12),
        ],
        _DisclaimerCard(text: result.disclaimer ?? ''),
        const SizedBox(height: 8),
        const _ModelFooter(),
      ],
    );
  }
}

class _LowConfidenceWarning extends StatelessWidget {
  const _LowConfidenceWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.yellow.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.yellow.shade700),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded,
              color: Colors.yellow.shade800, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'low_confidence_warning'.tr(),
              style: TextStyle(
                  fontSize: 13, color: Colors.yellow.shade900, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelFooter extends StatelessWidget {
  const _ModelFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        'model_footer'.tr(),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          color: Colors.grey.shade500,
          fontStyle: FontStyle.italic,
          height: 1.4,
        ),
      ),
    );
  }
}

class _ConfidenceCard extends StatelessWidget {
  final LeafResult result;
  const _ConfidenceCard({required this.result});

  bool get _isHealthy => result.disease == 'healthy';

  @override
  Widget build(BuildContext context) {
    final pct = ((result.confidence ?? 0) * 100).toStringAsFixed(1);
    final Color accentColor = _isHealthy
        ? Colors.green
        : (result.lowConfidence ? Colors.amber : Colors.orange);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _isHealthy
                  ? Icons.check_circle_rounded
                  : (result.lowConfidence
                      ? Icons.help_outline_rounded
                      : Icons.warning_rounded),
              color: _isHealthy
                  ? Colors.green.shade700
                  : (result.lowConfidence
                      ? Colors.amber.shade800
                      : Colors.orange.shade700),
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (result.disease ?? '').toUpperCase(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _isHealthy
                        ? Colors.green.shade700
                        : (result.lowConfidence
                            ? Colors.amber.shade800
                            : Colors.orange.shade800),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${'confidence'.tr()}: $pct%',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: result.confidence ?? 0,
                    backgroundColor: Colors.grey.shade200,
                    color: _isHealthy
                        ? Colors.green.shade600
                        : (result.lowConfidence
                            ? Colors.amber.shade600
                            : Colors.orange.shade600),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;
  final Color iconColor;
  final Color borderColor;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.content,
    required this.iconColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: iconColor, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: iconColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(content,
                style: const TextStyle(
                    fontSize: 14, height: 1.5, color: Colors.black87)),
          ],
        ),
      ),
    );
  }
}

class _DisclaimerCard extends StatelessWidget {
  final String text;
  const _DisclaimerCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              color: Colors.amber.shade700, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('disclaimer'.tr(),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.amber.shade800)),
                const SizedBox(height: 4),
                Text(text,
                    style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Colors.black54,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Feature 3: Feedback Section ─────────────────────────────────────────────

class _FeedbackSection extends StatelessWidget {
  final LeafResult result;
  final String? imagePath;
  final bool submitted;
  final VoidCallback onSubmitted;

  const _FeedbackSection({
    required this.result,
    this.imagePath,
    required this.submitted,
    required this.onSubmitted,
  });

  Future<void> _onPositive(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await FeedbackService.instance.submitPositive(uid: uid, result: result);
    onSubmitted();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('feedback_thanks'.tr()),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _onNegative(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _NegativeFeedbackSheet(
        result: result,
        imagePath: imagePath,
        onSubmitted: onSubmitted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (submitted) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                color: Colors.green.shade600, size: 18),
            const SizedBox(width: 8),
            Text(
              'feedback_submitted'.tr(),
              style: TextStyle(
                  fontSize: 13,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            'feedback_helpful'.tr(),
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _onPositive(context),
                  icon: const Text('👍', style: TextStyle(fontSize: 18)),
                  label: Text('feedback_yes'.tr(),
                      style: const TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green.shade700,
                    side: BorderSide(color: Colors.green.shade400),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _onNegative(context),
                  icon: const Text('👎', style: TextStyle(fontSize: 18)),
                  label: Text('feedback_no'.tr(),
                      style: const TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NegativeFeedbackSheet extends StatefulWidget {
  final LeafResult result;
  final String? imagePath;
  final VoidCallback onSubmitted;

  const _NegativeFeedbackSheet({
    required this.result,
    this.imagePath,
    required this.onSubmitted,
  });

  @override
  State<_NegativeFeedbackSheet> createState() => _NegativeFeedbackSheetState();
}

class _NegativeFeedbackSheetState extends State<_NegativeFeedbackSheet> {
  String? _selectedReason;
  bool _shareImage = false;
  bool _submitting = false;

  static const _reasons = [
    'feedback_wrong_disease',
    'feedback_not_cashew',
    'feedback_unclear',
    'feedback_other',
  ];

  Future<void> _submit() async {
    if (_selectedReason == null) return;
    setState(() => _submitting = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      await FeedbackService.instance.submitNegative(
        uid: uid,
        result: widget.result,
        reason: _selectedReason!,
        imageLocalPath: _shareImage ? widget.imagePath : null,
      );
      widget.onSubmitted();
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('feedback_submitted'.tr()),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (_) {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'feedback_reason_label'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._reasons.map((key) => RadioListTile<String>(
                value: key,
                groupValue: _selectedReason,
                title: Text(key.tr(), style: const TextStyle(fontSize: 14)),
                dense: true,
                activeColor: Colors.green.shade700,
                onChanged: (v) => setState(() => _selectedReason = v),
                contentPadding: EdgeInsets.zero,
              )),
          if (widget.imagePath != null) ...[
            const Divider(height: 24),
            CheckboxListTile(
              value: _shareImage,
              onChanged: (v) => setState(() => _shareImage = v ?? false),
              title: Text('feedback_share_image'.tr(),
                  style: const TextStyle(fontSize: 13)),
              subtitle: Text('feedback_consent_info'.tr(),
                  style:
                      TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              activeColor: Colors.green.shade700,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed:
                  (_selectedReason == null || _submitting) ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text('feedback_submit'.tr(),
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _GradientButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GradientButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
