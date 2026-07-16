import 'package:flutter/material.dart';

class CashewLogo extends StatelessWidget {
  final double size;
  const CashewLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(size: Size(size, size), painter: _CashewPainter()),
      );
}

class _CashewPainter extends CustomPainter {
  const _CashewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final s = w / 512;
    final cx = w / 2;
    final cy = w / 2;

    // ── Green badge ──────────────────────────────────────────────────
    final bgR = w * 0.48;
    final badgeOval = Rect.fromCircle(center: Offset(cx, cy), radius: bgR);
    final badgePath = Path()..addOval(badgeOval);

    canvas.drawPath(
      badgePath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.15, -0.25),
          radius: 1.0,
          colors: [
            Color(0xFF43A047),
            Color(0xFF2E7D32),
            Color(0xFF1B5E20),
            Color(0xFF145214),
          ],
          stops: [0.0, 0.35, 0.75, 1.0],
        ).createShader(badgeOval),
    );

    canvas.save();
    canvas.clipPath(badgePath);

    // Apple shifted slightly left so floating nuts fit on the right
    final apx = cx - 42 * s;
    final apy = cy + 8 * s;

    _drawApple(canvas, apx, apy, s);
    _drawGroove(canvas, apx, apy, s);
    _drawStemLeaf(canvas, apx, apy, s);
    _drawNut(canvas, apx - 38 * s, apy + 86 * s, s, 1.0, 2.4);
    _drawNut(canvas, cx + 90 * s, cy - 52 * s, s, 0.78, -0.35);
    _drawNut(canvas, cx + 82 * s, cy + 76 * s, s, 0.72, 0.40);

    _drawVignette(canvas, cx, cy, bgR, badgeOval);
    canvas.restore();
  }

  // ── Apple: wide bell shape (matches reference silhouette) ────────────
  Path _applePath(double ax, double ay, double s) {
    final rw = 76 * s;
    final rh = 98 * s;
    return Path()
      ..moveTo(ax, ay - rh)
      ..cubicTo(ax + rw * 0.28, ay - rh, ax + rw, ay - rh * 0.62,
          ax + rw, ay - rh * 0.18)
      ..cubicTo(ax + rw, ay + rh * 0.22, ax + rw * 0.72, ay + rh * 0.76,
          ax + rw * 0.32, ay + rh)
      ..cubicTo(ax + rw * 0.12, ay + rh, ax - rw * 0.12, ay + rh,
          ax - rw * 0.32, ay + rh)
      ..cubicTo(ax - rw * 0.72, ay + rh * 0.76, ax - rw, ay + rh * 0.22,
          ax - rw, ay - rh * 0.18)
      ..cubicTo(ax - rw, ay - rh * 0.62, ax - rw * 0.28, ay - rh, ax,
          ay - rh)
      ..close();
  }

  void _drawApple(Canvas canvas, double ax, double ay, double s) {
    final apple = _applePath(ax, ay, s);
    final r = apple.getBounds();

    canvas.drawPath(
      apple.shift(Offset(4 * s, 9 * s)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 16 * s),
    );

    canvas.drawPath(
      apple,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.52),
          radius: 1.35,
          colors: const [
            Color(0xFFFF7043),
            Color(0xFFF44336),
            Color(0xFFD32F2F),
            Color(0xFFB71C1C),
            Color(0xFF7F0000),
          ],
          stops: const [0.0, 0.14, 0.44, 0.74, 1.0],
        ).createShader(r),
    );

    canvas.save();
    canvas.clipPath(apple);
    canvas.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.62),
          radius: 0.60,
          colors: const [Color(0x50FFFFFF), Color(0x00FFFFFF)],
        ).createShader(r),
    );
    canvas.restore();
  }

  // ── Center groove (the white crease between the two lobes) ──────────
  void _drawGroove(Canvas canvas, double ax, double ay, double s) {
    canvas.drawPath(
      Path()
        ..moveTo(ax + 5 * s, ay - 82 * s)
        ..cubicTo(ax + 6 * s, ay - 40 * s, ax + 7 * s, ay + 20 * s,
            ax + 10 * s, ay + 74 * s),
      Paint()
        ..color = const Color(0x28000000)
        ..strokeWidth = 5 * s
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(ax + 5 * s, ay - 82 * s)
        ..cubicTo(ax + 6 * s, ay - 40 * s, ax + 7 * s, ay + 20 * s,
            ax + 10 * s, ay + 74 * s),
      Paint()
        ..color = const Color(0x20FFFFFF)
        ..strokeWidth = 2.5 * s
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  // ── Stem + leaf ──────────────────────────────────────────────────────
  void _drawStemLeaf(Canvas canvas, double ax, double ay, double s) {
    // Stem
    canvas.drawPath(
      Path()
        ..moveTo(ax + 2 * s, ay - 98 * s)
        ..cubicTo(ax + 4 * s, ay - 118 * s, ax + 8 * s, ay - 138 * s,
            ax + 6 * s, ay - 158 * s),
      Paint()
        ..color = const Color(0xFF4E342E)
        ..strokeWidth = 11 * s
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Leaf body
    final lx = ax + 10 * s;
    final ly = ay - 138 * s;
    final leaf = Path()
      ..moveTo(lx, ly)
      ..cubicTo(lx + 28 * s, ly - 28 * s, lx + 70 * s, ly - 20 * s,
          lx + 62 * s, ly + 10 * s)
      ..cubicTo(lx + 52 * s, ly + 32 * s, lx + 12 * s, ly + 18 * s, lx, ly)
      ..close();

    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0xFF81C784), Color(0xFF2E7D32)],
        ).createShader(leaf.getBounds()),
    );

    // Leaf center vein
    canvas.drawPath(
      Path()
        ..moveTo(lx, ly)
        ..quadraticBezierTo(lx + 32 * s, ly - 1 * s, lx + 62 * s, ly + 10 * s),
      Paint()
        ..color = const Color(0xFF1B5E20)
        ..strokeWidth = 2 * s
        ..style = PaintingStyle.stroke,
    );

    // Small side veins
    for (int i = 1; i <= 3; i++) {
      final t = i / 4.0;
      final vx = lx + t * 62 * s;
      final vy = ly + (t - 0.5).abs() * 8 * s - 4 * s;
      canvas.drawPath(
        Path()
          ..moveTo(vx, vy)
          ..lineTo(vx + 10 * s, vy - 10 * s),
        Paint()
          ..color = const Color(0xFF1B5E20)
          ..strokeWidth = 1.2 * s
          ..style = PaintingStyle.stroke,
      );
      canvas.drawPath(
        Path()
          ..moveTo(vx, vy)
          ..lineTo(vx + 10 * s, vy + 8 * s),
        Paint()
          ..color = const Color(0xFF1B5E20)
          ..strokeWidth = 1.2 * s
          ..style = PaintingStyle.stroke,
      );
    }
  }

  // ── Cashew nut shape (reused for attached + floating) ────────────────
  void _drawNut(Canvas canvas, double nx, double ny, double s, double scale,
      double rotAngle) {
    final sc = s * scale;

    canvas.save();
    canvas.translate(nx, ny);
    canvas.rotate(rotAngle);
    canvas.translate(-nx, -ny);

    final nut = Path()
      ..moveTo(nx + 18 * sc, ny - 8 * sc)
      ..cubicTo(nx + 52 * sc, ny + 6 * sc, nx + 64 * sc, ny + 38 * sc,
          nx + 56 * sc, ny + 66 * sc)
      ..cubicTo(nx + 48 * sc, ny + 84 * sc, nx + 26 * sc, ny + 90 * sc,
          nx + 4 * sc, ny + 80 * sc)
      ..cubicTo(nx - 14 * sc, ny + 66 * sc, nx - 16 * sc, ny + 38 * sc,
          nx + 2 * sc, ny + 16 * sc)
      ..cubicTo(nx + 8 * sc, ny + 4 * sc, nx + 13 * sc, ny - 4 * sc,
          nx + 18 * sc, ny - 8 * sc)
      ..close();

    final nb = nut.getBounds();

    canvas.drawPath(
      nut.shift(Offset(2 * s, 4 * s)),
      Paint()
        ..color = const Color(0x44000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 * s),
    );

    canvas.drawPath(
      nut,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFFEDD89E),
            Color(0xFFD4A853),
            Color(0xFFB8843A),
            Color(0xFF7A5018),
          ],
          stops: const [0.0, 0.28, 0.62, 1.0],
        ).createShader(nb),
    );

    // Inner concave shadow
    canvas.drawPath(
      Path()
        ..moveTo(nx + 2 * sc, ny + 16 * sc)
        ..cubicTo(nx - 16 * sc, ny + 38 * sc, nx - 14 * sc, ny + 66 * sc,
            nx + 4 * sc, ny + 80 * sc),
      Paint()
        ..color = const Color(0x38281400)
        ..strokeWidth = 3 * sc
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Highlight
    canvas.save();
    canvas.clipPath(nut);
    canvas.drawRect(
      nb,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.10, -0.60),
          radius: 0.50,
          colors: const [Color(0x66FFFDE7), Color(0x00FFFDE7)],
        ).createShader(nb),
    );
    canvas.restore();

    canvas.restore(); // undo rotation
  }

  // ── Edge vignette ────────────────────────────────────────────────────
  void _drawVignette(
      Canvas canvas, double cx, double cy, double bgR, Rect badgeOval) {
    canvas.drawCircle(
      Offset(cx, cy),
      bgR,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: const [Colors.transparent, Color(0x44000000)],
          stops: const [0.60, 1.0],
        ).createShader(badgeOval),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      bgR - 1.5,
      Paint()
        ..color = const Color(0x18FFFFFF)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
