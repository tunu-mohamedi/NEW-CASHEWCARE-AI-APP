import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../backend/scan_storage_service.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../auth/providers/auth_provider.dart';
import '../../leaf_ai/models/scan_record.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final uid = authState.valueOrNull?.uid ?? '';
    final profileAsync =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)) : null;
    final user = profileAsync?.valueOrNull;
    // Use dedicated role stream — updates independently of full profile load timing
    final isAdmin = ref.watch(userRoleStreamProvider).valueOrNull == 'admin';
    final scanCount =
        uid.isNotEmpty ? ScanStorageService.instance.getUserScans(uid).length : 0;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFFC8780A),
              onRefresh: () async {
                if (uid.isNotEmpty) {
                  ref.invalidate(userProfileProvider(uid));
                  await ref.read(userProfileProvider(uid).future);
                }
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _DashboardHeader(
              displayName: user?.fullName ?? authState.valueOrNull?.displayName ?? '',
              username: user?.username ?? '',
              photoUrl: user?.photoUrl,
              scanCount: scanCount,
              uid: uid,
              ref: ref,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _SectionLabel('leaf_analyzer'.tr()),
                const SizedBox(height: 10),
                _LeafAnalyzerCard(onTap: () => context.go('/analyzer')),
                const SizedBox(height: 14),
                _OfficerCard(onTap: () => context.go('/specialist')),
                const SizedBox(height: 24),
                if (isAdmin) ...[
                  _SectionLabel('quick_actions'.tr()),
                  const SizedBox(height: 10),
                  _AdminCard(onTap: () => context.go('/admin')),
                  const SizedBox(height: 20),
                ],
                if (uid.isNotEmpty) _ScanTrendsCard(uid: uid),
                const SizedBox(height: 14),
                _AnalyticsCard(onTap: () => context.go('/analytics')),
              ]),
            ),
          ),
        ],
      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String displayName;
  final String username;
  final String? photoUrl;
  final int scanCount;
  final String uid;
  final WidgetRef ref;

  const _DashboardHeader({
    required this.displayName,
    required this.username,
    required this.photoUrl,
    required this.scanCount,
    required this.uid,
    required this.ref,
  });

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final firstName =
        displayName.isNotEmpty ? displayName.split(' ').first : 'Farmer';

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF7A4A04), Color(0xFFC8780A), Color(0xFFDDA028)],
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.eco, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        const Text('CashewCare AI',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _HeaderAction(
                    icon: Icons.language,
                    onTap: () {
                      final cur = context.locale;
                      context.setLocale(cur.languageCode == 'en'
                          ? const Locale('sw')
                          : const Locale('en'));
                    },
                  ),
                  const SizedBox(width: 8),
                  _HeaderAction(
                    icon: Icons.logout_rounded,
                    onTap: () async {
                      await ref.read(authServiceProvider).logout();
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // User info row
              Row(
                children: [
                  // Avatar — taps to profile hub
                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: Stack(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 3),
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          child: ClipOval(
                            child: photoUrl != null && photoUrl!.isNotEmpty
                                ? Image.network(
                                    photoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _AvatarInitials(
                                            name: displayName),
                                  )
                                : _AvatarInitials(name: displayName),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName.isNotEmpty ? displayName : 'Farmer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (username.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '@$username',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.agriculture,
                                  color: Colors.white, size: 12),
                              SizedBox(width: 4),
                              Text('Cashew Farmer',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Stats row
              Row(
                children: [
                  _StatChip(
                    icon: Icons.document_scanner_outlined,
                    label: '$scanCount ${'hub_scans'.tr()}',
                  ),
                  const SizedBox(width: 10),
                  _StatChip(
                    icon: Icons.cloud_done_outlined,
                    label: 'Synced',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarInitials extends StatelessWidget {
  final String name;
  const _AvatarInitials({required this.name});

  @override
  Widget build(BuildContext context) {
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Container(
      color: Colors.white.withValues(alpha: 0.2),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _LeafAnalyzerCard extends StatelessWidget {
  final VoidCallback onTap;
  const _LeafAnalyzerCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 130,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFFC8780A), Color(0xFFDDA028)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFC8780A).withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 20,
              bottom: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.eco_rounded,
                        color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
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
                        const SizedBox(height: 4),
                        Text(
                          'take_photo'.tr(),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AnalyticsCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1565C0).withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 24),
            const SizedBox(width: 10),
            Text(
              'analytics'.tr(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white70, size: 14),
          ],
        ),
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AdminCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFB71C1C), Color(0xFFE53935)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFB71C1C).withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.admin_panel_settings_rounded,
                color: Colors.white, size: 24),
            const SizedBox(width: 10),
            Text(
              'admin_panel'.tr(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white70, size: 14),
          ],
        ),
      ),
    );
  }
}

// ─── Officer entry card ───────────────────────────────────────────────────────

class _OfficerCard extends StatelessWidget {
  final VoidCallback onTap;
  const _OfficerCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFC8780A), Color(0xFFDDA028)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFC8780A).withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -16,
              top: -16,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.support_agent_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'talk_to_officer'.tr(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'talk_to_officer_subtitle'.tr(),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridItem {
  final IconData icon;
  final String label;
  final Color color;
  final List<Color> gradient;
  final VoidCallback onTap;
  const _GridItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.gradient,
    required this.onTap,
  });
}

class _QuickGrid extends StatelessWidget {
  final bool isAdmin;
  const _QuickGrid({required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    final items = [
      _GridItem(
        icon: Icons.chat_bubble_outline_rounded,
        label: 'chat_assistant'.tr(),
        color: const Color(0xFF1565C0),
        gradient: [const Color(0xFF1976D2), const Color(0xFF42A5F5)],
        onTap: () => context.go('/chat'),
      ),
      _GridItem(
        icon: Icons.history_rounded,
        label: 'history'.tr(),
        color: const Color(0xFFE65100),
        gradient: [const Color(0xFFF57C00), const Color(0xFFFFB74D)],
        onTap: () => context.go('/history'),
      ),
      _GridItem(
        icon: Icons.person_outline_rounded,
        label: 'profile'.tr(),
        color: const Color(0xFF6A1B9A),
        gradient: [const Color(0xFF7B1FA2), const Color(0xFFCE93D8)],
        onTap: () => context.go('/profile'),
      ),
      _GridItem(
        icon: Icons.help_outline_rounded,
        label: 'help_center'.tr(),
        color: const Color(0xFF00695C),
        gradient: [const Color(0xFF00897B), const Color(0xFF80CBC4)],
        onTap: () => context.go('/help'),
      ),
    ];

    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.1,
          children: items.map((item) => _GridCard(item: item)).toList(),
        ),
        if (isAdmin) ...[
          const SizedBox(height: 14),
          _AdminCard(onTap: () => context.go('/admin')),
        ],
      ],
    );
  }
}

// ─── Feature 6: 7-Day Scan Trends ────────────────────────────────────────────

class _ScanTrendsCard extends StatelessWidget {
  final String uid;
  const _ScanTrendsCard({required this.uid});

  @override
  Widget build(BuildContext context) {
    final scans = ScanStorageService.instance.getUserScans(uid);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final days = List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final dayScans = scans.where((s) {
        final d = DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day);
        return d == day;
      }).toList();
      return _DayStat(
        day: day,
        total: dayScans.length,
        diseased: dayScans
            .where((s) => !s.rejected && s.disease != 'healthy')
            .length,
      );
    });

    final hasData = days.any((d) => d.total > 0);
    final maxY = days.fold<double>(
        1, (prev, d) => d.total.toDouble() > prev ? d.total.toDouble() : prev);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline_rounded,
                  color: Theme.of(context).colorScheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'trends_7_days'.tr(),
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text('no_scans_yet'.tr(),
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 13)),
              ),
            )
          else
            SizedBox(
              height: 100,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY + 0.5,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (val, meta) {
                          final i = val.toInt();
                          if (i < 0 || i >= days.length) {
                            return const SizedBox.shrink();
                          }
                          final d = days[i].day;
                          return Text(
                            '${d.month}/${d.day}',
                            style: const TextStyle(
                                fontSize: 9, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  barGroups: days.asMap().entries.map((e) {
                    final i = e.key;
                    final d = e.value;
                    if (d.total == 0) {
                      return BarChartGroupData(x: i, barRods: [
                        BarChartRodData(
                          toY: 0.15,
                          color: Colors.grey.shade200,
                          width: 16,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ]);
                    }
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: d.total.toDouble(),
                        color: d.diseased > 0
                            ? Colors.orange.shade600
                            : Colors.green.shade600,
                        width: 16,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              _TrendLegend(
                  color: Colors.green.shade600,
                  label: 'healthy'.tr()),
              const SizedBox(width: 16),
              _TrendLegend(
                  color: Colors.orange.shade600,
                  label: 'diseased_scans'.tr()),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayStat {
  final DateTime day;
  final int total;
  final int diseased;
  const _DayStat(
      {required this.day, required this.total, required this.diseased});
}

class _TrendLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _TrendLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _GridCard extends StatelessWidget {
  final _GridItem item;
  const _GridCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          boxShadow: [
            BoxShadow(
              color: item.color.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -10,
              top: -10,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: item.gradient
                        .map((c) => c.withValues(alpha: 0.1))
                        .toList(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: item.gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: Colors.white, size: 24),
                  ),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
