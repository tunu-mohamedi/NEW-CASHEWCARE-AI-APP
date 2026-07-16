import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../backend/scan_storage_service.dart';
import '../../leaf_ai/models/scan_record.dart';

enum _Period { week, month }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _Period _period = _Period.week;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final scans = ScanStorageService.instance.getUserScans(uid);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        title: Text('analytics'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: scans.isEmpty
          ? _EmptyAnalytics()
          : Column(
              children: [
                // Period toggle
                Container(
                  color: const Color(0xFF1B5E20),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      _PeriodChip(
                        label: 'This Week',
                        selected: _period == _Period.week,
                        onTap: () => setState(() => _period = _Period.week),
                      ),
                      const SizedBox(width: 8),
                      _PeriodChip(
                        label: 'This Month',
                        selected: _period == _Period.month,
                        onTap: () => setState(() => _period = _Period.month),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _AnalyticsContent(
                    scans: scans,
                    period: _period,
                  ),
                ),
              ],
            ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PeriodChip(
      {required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white
              : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: Colors.white.withValues(alpha: selected ? 0 : 0.3)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? const Color(0xFF1B5E20)
                : Colors.white,
            fontWeight:
                selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ─── Empty state ─────────────────────────────────────────────────────────────

class _EmptyAnalytics extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bar_chart_rounded,
              size: 80, color: Colors.grey.withValues(alpha: 0.35)),
          const SizedBox(height: 16),
          Text('no_analytics'.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: Colors.grey)),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => context.go('/analyzer'),
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text('leaf_analyzer'.tr()),
          ),
        ],
      ),
    );
  }
}

// ─── Main content ──���──────────────────────────────────────────────────────────

class _AnalyticsContent extends StatelessWidget {
  final List<ScanRecord> scans;
  final _Period period;
  const _AnalyticsContent({required this.scans, required this.period});

  @override
  Widget build(BuildContext context) {
    final days = period == _Period.week ? 7 : 30;
    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: days));
    final periodScans =
        scans.where((s) => s.createdAt.isAfter(cutoff)).toList();

    // Compute stats for the selected period
    final total = periodScans.length;
    final healthy =
        periodScans.where((s) => !s.rejected && s.disease == 'healthy').length;
    final diseased = periodScans
        .where((s) =>
            !s.rejected && s.disease != null && s.disease != 'healthy')
        .length;
    final rejected = periodScans.where((s) => s.rejected).length;
    final synced = periodScans.where((s) => s.synced).length;

    // Disease frequency map for period
    final Map<String, int> diseaseMap = {};
    for (final s in periodScans) {
      if (!s.rejected && s.disease != null && s.disease != 'healthy') {
        diseaseMap[s.disease!] = (diseaseMap[s.disease!] ?? 0) + 1;
      }
    }
    final sortedDiseases = diseaseMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Daily activity for the selected period
    final List<_DayActivity> activity = List.generate(days, (i) {
      final day = now.subtract(Duration(days: days - 1 - i));
      final dayScans = periodScans.where((s) =>
          s.createdAt.year == day.year &&
          s.createdAt.month == day.month &&
          s.createdAt.day == day.day);
      final healthyCount =
          dayScans.where((s) => !s.rejected && s.disease == 'healthy').length;
      final diseasedCount = dayScans
          .where((s) =>
              !s.rejected && s.disease != null && s.disease != 'healthy')
          .length;
      return _DayActivity(
        day: day,
        count: dayScans.length,
        healthyCount: healthyCount,
        diseasedCount: diseasedCount,
      );
    });

    final healthScore = total > 0
        ? ((healthy / max(total - rejected, 1)) * 100).round()
        : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        // ── Summary cards ─────────────────────────────
        _SectionTitle('scan_activity'.tr()),
        const SizedBox(height: 10),
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              _StatRow(
                label: 'total_scans'.tr(),
                value: '$total',
                icon: Icons.document_scanner_outlined,
                color: const Color(0xFF1565C0),
              ),
              const Divider(height: 1, indent: 56),
              _StatRow(
                label: 'healthy_scans'.tr(),
                value: '$healthy',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF2E7D32),
              ),
              const Divider(height: 1, indent: 56),
              _StatRow(
                label: 'diseased_scans'.tr(),
                value: '$diseased',
                icon: Icons.warning_amber_outlined,
                color: const Color(0xFFE65100),
              ),
              const Divider(height: 1, indent: 56),
              _StatRow(
                label: 'rejected_scans'.tr(),
                value: '$rejected',
                icon: Icons.cancel_outlined,
                color: const Color(0xFFB71C1C),
              ),
              const Divider(height: 1, indent: 56),
              _StatRow(
                label: 'synced_scans'.tr(),
                value: '$synced',
                icon: Icons.cloud_done_outlined,
                color: const Color(0xFF6A1B9A),
              ),
              const Divider(height: 1, indent: 56),
              _HealthScoreRow(score: healthScore),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ── Donut chart ───────────────────────────────
        if (total > 0) ...[
          _SectionTitle('disease_breakdown'.tr()),
          const SizedBox(height: 12),
          _DonutChartCard(
            healthy: healthy,
            diseased: diseased,
            rejected: rejected,
          ),
          const SizedBox(height: 24),
        ],

        // ── Top diseases ──��───────────────────────────
        if (sortedDiseases.isNotEmpty) ...[
          _SectionTitle('top_diseases'.tr()),
          const SizedBox(height: 12),
          _DiseaseBreakdownCard(diseases: sortedDiseases),
          const SizedBox(height: 24),
        ],

        // ── Activity chart ────────────────────────────
        _SectionTitle(
            period == _Period.week ? 'trends_7_days'.tr() : 'last_14_days'.tr()),
        const SizedBox(height: 12),
        _ActivityChart(activity: activity),
      ],
    );
  }
}

// ─── Section title ───────────��────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

// ─── Stat row (vertical list item) ───────────────────────────────────────────

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthScoreRow extends StatelessWidget {
  final int score;
  const _HealthScoreRow({required this.score});

  Color get _color {
    if (score >= 75) return const Color(0xFF2E7D32);
    if (score >= 50) return const Color(0xFFF57F17);
    return const Color(0xFFB71C1C);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(Icons.favorite_outline, color: _color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'health_score'.tr(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            '$score%',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Donut chart ───────────────���──────────────────────────────────────────────

class _DonutChartCard extends StatelessWidget {
  final int healthy;
  final int diseased;
  final int rejected;

  const _DonutChartCard({
    required this.healthy,
    required this.diseased,
    required this.rejected,
  });

  @override
  Widget build(BuildContext context) {
    final total = healthy + diseased + rejected;
    final slices = [
      if (healthy > 0)
        _PieSlice(
          value: healthy / total,
          color: const Color(0xFF2E7D32),
          label: 'healthy_scans'.tr(),
          count: healthy,
        ),
      if (diseased > 0)
        _PieSlice(
          value: diseased / total,
          color: const Color(0xFFE65100),
          label: 'diseased_scans'.tr(),
          count: diseased,
        ),
      if (rejected > 0)
        _PieSlice(
          value: rejected / total,
          color: const Color(0xFFB71C1C),
          label: 'rejected_scans'.tr(),
          count: rejected,
        ),
    ];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: CustomPaint(
                painter: _DonutPainter(slices: slices),
                child: Center(
                  child: Text(
                    '$total',
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: slices
                    .map((s) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(s.label,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                              Text(
                                '${(s.value * 100).round()}%',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: s.color),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PieSlice {
  final double value;
  final Color color;
  final String label;
  final int count;
  const _PieSlice(
      {required this.value,
      required this.color,
      required this.label,
      required this.count});

  double get sweep => value * 2 * pi;
}

class _DonutPainter extends CustomPainter {
  final List<_PieSlice> slices;
  const _DonutPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = min(size.width, size.height) / 2;
    final innerRadius = outerRadius * 0.55;
    double startAngle = -pi / 2;

    for (final slice in slices) {
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.fill;
      final path = Path()
        ..moveTo(
            center.dx + innerRadius * cos(startAngle),
            center.dy + innerRadius * sin(startAngle))
        ..arcTo(Rect.fromCircle(center: center, radius: outerRadius),
            startAngle, slice.sweep, false)
        ..arcTo(Rect.fromCircle(center: center, radius: innerRadius),
            startAngle + slice.sweep, -slice.sweep, false)
        ..close();
      canvas.drawPath(path, paint);
      startAngle += slice.sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.slices != slices;
}

// ─── Disease breakdown ────────────────────────────────────────────────────────

class _DiseaseBreakdownCard extends StatelessWidget {
  final List<MapEntry<String, int>> diseases;
  const _DiseaseBreakdownCard({required this.diseases});

  @override
  Widget build(BuildContext context) {
    final maxCount = diseases.first.value;
    final palette = [
      const Color(0xFFE65100),
      const Color(0xFFF57F17),
      const Color(0xFF6A1B9A),
      const Color(0xFF1565C0),
      const Color(0xFF00695C),
    ];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: diseases.take(5).toList().asMap().entries.map((entry) {
            final i = entry.key;
            final disease = entry.value;
            final color = palette[i % palette.length];
            final ratio = disease.value / maxCount;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          disease.key
                              .replaceAll('_', ' ')
                              .split(' ')
                              .map((w) => w.isNotEmpty
                                  ? w[0].toUpperCase() + w.substring(1)
                                  : w)
                              .join(' '),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${disease.value}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        Container(
                          height: 8,
                          width: constraints.maxWidth,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          height: 8,
                          width: constraints.maxWidth * ratio,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─── 14-day activity chart ─────��──────────────────────────���───────────────────

class _DayActivity {
  final DateTime day;
  final int count;
  final int healthyCount;
  final int diseasedCount;
  const _DayActivity({
    required this.day,
    required this.count,
    required this.healthyCount,
    required this.diseasedCount,
  });
}

class _ActivityChart extends StatelessWidget {
  final List<_DayActivity> activity;
  const _ActivityChart({required this.activity});

  @override
  Widget build(BuildContext context) {
    final maxCount = activity.map((d) => d.count).reduce(max).clamp(1, 999);

    const double chartH = 90;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          children: [
            SizedBox(
              height: chartH,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: activity.map((d) {
                  final greenH = d.healthyCount == 0
                      ? 0.0
                      : (d.healthyCount / maxCount) * chartH;
                  final orangeH = d.diseasedCount == 0
                      ? 0.0
                      : (d.diseasedCount / maxCount) * chartH;
                  final isEmpty = d.count == 0;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (orangeH > 0)
                            Container(
                              height: orangeH,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE65100),
                                borderRadius: BorderRadius.vertical(
                                  top: const Radius.circular(3),
                                  bottom: greenH > 0
                                      ? Radius.zero
                                      : const Radius.circular(3),
                                ),
                              ),
                            ),
                          if (greenH > 0)
                            Container(
                              height: greenH,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E7D32),
                                borderRadius: BorderRadius.vertical(
                                  top: orangeH > 0
                                      ? Radius.zero
                                      : const Radius.circular(3),
                                  bottom: const Radius.circular(3),
                                ),
                              ),
                            ),
                          if (isEmpty)
                            Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('dd MMM').format(activity.first.day),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
                Text(
                  DateFormat('dd MMM').format(activity.last.day),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Legend(color: const Color(0xFF2E7D32), label: 'healthy_scans'.tr()),
                const SizedBox(width: 16),
                _Legend(color: const Color(0xFFE65100), label: 'diseased_scans'.tr()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}
