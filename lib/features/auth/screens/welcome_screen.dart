import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<double> _slideUp;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        duration: const Duration(milliseconds: 1400), vsync: this);
    _fade = CurvedAnimation(
        parent: _ctrl, curve: const Interval(0.0, 0.65, curve: Curves.easeOut));
    _scale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.75, curve: Curves.elasticOut)),
    );
    _slideUp = Tween<double>(begin: 40, end: 0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.30, 0.85, curve: Curves.easeOutCubic)),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      backgroundColor: const Color(0xFF040E07),
      body: Stack(
        children: [
          // ── Painted orchard background ───────────────────────────────
          Positioned.fill(
            child: CustomPaint(painter: const _OrchardPainter()),
          ),

          // ── Content ──────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Logo + title — top expanded area
                Expanded(
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _ctrl,
                      builder: (_, __) => FadeTransition(
                        opacity: _fade,
                        child: ScaleTransition(
                          scale: _scale,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Glowing halo behind logo
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 148,
                                    height: 148,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFDDA028)
                                              .withValues(alpha: 0.30),
                                          blurRadius: 60,
                                          spreadRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Image.asset('assets/icon/cashew_app_logo.png', width: 120, height: 120, fit: BoxFit.contain),
                                ],
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                'CashewCare',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFD54F)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFFFD54F)
                                        .withValues(alpha: 0.30),
                                  ),
                                ),
                                child: const Text(
                                  'AI · Disease Detection',
                                  style: TextStyle(
                                    color: Color(0xFFFFD54F),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'welcome'.tr(),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom panel — slide up + fade in
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _slideUp.value),
                    child: FadeTransition(
                      opacity: _fade,
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'choose_language'.tr(),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.50),
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _LangChip(
                                    label: 'English',
                                    selected: locale.languageCode == 'en',
                                    onTap: () =>
                                        context.setLocale(const Locale('en')),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _LangChip(
                                    label: 'Kiswahili',
                                    selected: locale.languageCode == 'sw',
                                    onTap: () =>
                                        context.setLocale(const Locale('sw')),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _PrimaryButton(
                              label: 'login'.tr(),
                              onTap: () => context.go('/login'),
                            ),
                            const SizedBox(height: 10),
                            _OutlineButton(
                              label: 'register'.tr(),
                              onTap: () => context.go('/register'),
                            ),
                          ],
                        ),
                      ),
                    ),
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

// ── Language chip ─────────────────────────────────────────────────────────────
class _LangChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _LangChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFDDA028).withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFFDDA028)
                : Colors.white.withValues(alpha: 0.18),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? const Color(0xFF4ADE80)
                  : Colors.white.withValues(alpha: 0.65),
              fontWeight:
                  selected ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Primary button ────────────────────────────────────────────────────────────
class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFC8780A), Color(0xFFDDA028)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFC8780A).withValues(alpha: 0.50),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Outline button ────────────────────────────────────────────────────────────
class _OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white.withValues(alpha: 0.85),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

// ── Orchard background painter ────────────────────────────────────────────────
class _OrchardPainter extends CustomPainter {
  const _OrchardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── Sky gradient ─────────────────────────────────────────────────────
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF030A05),
            Color(0xFF08200E),
            Color(0xFF0D3016),
            Color(0xFF163A1C),
            Color(0xFF1A4A22),
          ],
          stops: [0.0, 0.20, 0.45, 0.70, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // ── Golden sun glow ───────────────────────────────────────────────────
    final sunX = w * 0.82;
    final sunY = h * 0.11;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = RadialGradient(
          center: Alignment(sunX / w * 2 - 1, sunY / h * 2 - 1),
          radius: 0.85,
          colors: const [
            Color(0x55FFD54F),
            Color(0x30FF8F00),
            Color(0x08FF6F00),
            Colors.transparent,
          ],
          stops: const [0.0, 0.30, 0.60, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Sun disc
    canvas.drawCircle(
      Offset(sunX, sunY), 30,
      Paint()
        ..color = const Color(0x55FFD54F)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );
    canvas.drawCircle(
      Offset(sunX, sunY), 14,
      Paint()
        ..color = const Color(0x90FFECB3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Light rays
    final rayPaint = Paint()
      ..color = const Color(0x07FFD54F)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 10; i++) {
      final angle = -pi * 0.85 + i * (pi * 0.28);
      canvas.drawPath(
        Path()
          ..moveTo(sunX, sunY)
          ..lineTo(sunX + cos(angle) * w * 2.2, sunY + sin(angle) * h * 2.2)
          ..lineTo(sunX + cos(angle + 0.14) * w * 2.2,
              sunY + sin(angle + 0.14) * h * 2.2)
          ..close(),
        rayPaint,
      );
    }

    // ── Rolling hills (back → front) ─────────────────────────────────────
    _hill(canvas, w, h, 0.36, const Color(0x500E2213), 22);
    _hill(canvas, w, h, 0.44, const Color(0xFF0F1F12), 16);
    _hill(canvas, w, h, 0.52, const Color(0xFF121E14), 11);

    // ── Far trees ────────────────────────────────────────────────────────
    for (int i = 0; i < 10; i++) {
      _tree(canvas, w * (0.04 + i * 0.105), h * 0.50,
          w * 0.022, h * 0.068,
          const Color(0xFF0E2010), const Color(0xFF1A4D1F));
    }

    // ── Mid trees ────────────────────────────────────────────────────────
    final midXf = [0.02, 0.13, 0.26, 0.40, 0.55, 0.68, 0.82, 0.95];
    for (final xf in midXf) {
      _tree(canvas, w * xf, h * 0.60,
          w * 0.036, h * 0.105,
          const Color(0xFF132913), const Color(0xFF2A6B2A));
    }

    // ── Ground ───────────────────────────────────────────────────────────
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.68, w, h * 0.32),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1B0D), Color(0xFF050A06)],
        ).createShader(Rect.fromLTWH(0, h * 0.68, w, h * 0.32)),
    );

    // Grass blades
    final grassPaint = Paint()
      ..color = const Color(0x281B5E20)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const gxf = [
      0.05, 0.11, 0.18, 0.24, 0.31, 0.38, 0.45, 0.52,
      0.59, 0.66, 0.73, 0.80, 0.87, 0.93
    ];
    for (final xf in gxf) {
      final gx = w * xf;
      final gy = h * 0.68 + 5;
      canvas.drawLine(Offset(gx - 2, gy + 10), Offset(gx, gy), grassPaint);
      canvas.drawLine(Offset(gx + 3, gy + 10), Offset(gx + 1, gy), grassPaint);
    }

    // ── Bottom fade (so bottom panel reads over background) ───────────────
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.48, w, h * 0.52),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, const Color(0xFF020704)],
        ).createShader(Rect.fromLTWH(0, h * 0.48, w, h * 0.52)),
    );

    // ── Corner decorative leaves ──────────────────────────────────────────
    _leaf(canvas, w * 0.06, h * 0.21, 30, -0.28);
    _leaf(canvas, w * 0.90, h * 0.18, 24, 0.55);
    _leaf(canvas, w * 0.08, h * 0.76, 20, 1.15);
    _leaf(canvas, w * 0.87, h * 0.79, 22, -0.90);
  }

  void _hill(Canvas canvas, double w, double h, double yFrac, Color color,
      double amp) {
    final y0 = h * yFrac;
    final path = Path()..moveTo(0, h);
    path.lineTo(0, y0 + sin(0) * amp);
    final steps = 40;
    for (int i = 0; i <= steps; i++) {
      final x = w * i / steps;
      path.lineTo(x, y0 + sin(x / w * pi * 3.5) * amp);
    }
    path.lineTo(w, h);
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _tree(Canvas canvas, double cx, double baseY, double rw, double rh,
      Color dark, Color light) {
    // Trunk
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, baseY - rh * 0.18),
            width: rw * 0.30,
            height: rh * 0.40),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF291508),
    );
    // Shadow canopy
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx + 2, baseY - rh * 0.60),
          width: rw * 2.6,
          height: rh * 0.88),
      Paint()..color = dark,
    );
    // Lit canopy
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx - 2, baseY - rh * 0.68),
          width: rw * 1.85,
          height: rh * 0.65),
      Paint()..color = light,
    );
    // Specular highlight
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx - rw * 0.45, baseY - rh * 0.82),
          width: rw * 0.55,
          height: rh * 0.18),
      Paint()..color = light.withValues(alpha: 0.5),
    );
  }

  void _leaf(Canvas canvas, double x, double y, double sz, double rot) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rot);
    final body = Path()
      ..moveTo(0, 0)
      ..cubicTo(sz * 0.50, -sz * 0.50, sz * 1.20, -sz * 0.40, sz, 0)
      ..cubicTo(sz * 0.80, sz * 0.30, sz * 0.30, sz * 0.28, 0, 0)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0x16388E3C));
    canvas.drawLine(
      Offset.zero,
      Offset(sz, 0),
      Paint()
        ..color = const Color(0x16388E3C)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
