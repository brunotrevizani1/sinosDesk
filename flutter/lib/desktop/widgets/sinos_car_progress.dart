import 'dart:math' as math;

import 'package:flutter/material.dart';

class SinosCarProgress extends StatefulWidget {
  const SinosCarProgress({Key? key}) : super(key: key);

  @override
  State<SinosCarProgress> createState() => _SinosCarProgressState();
}

class _SinosCarProgressState extends State<SinosCarProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 4))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const carW = 64.0, carH = 30.0;
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 44,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final bounce = (_c.value * 24 % 2 < 1) ? 0.0 : 1.5;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                      painter: _RoadPainter(_c.value, Colors.white38)),
                ),
                Positioned(
                  left: -carW + (w + carW) * _c.value,
                  bottom: 4 + bounce,
                  child: CustomPaint(
                    size: const Size(carW, carH),
                    painter: _CarPainter(_c.value * 40 * math.pi, color),
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }
}

class _CarPainter extends CustomPainter {
  final double wheelAngle;
  final Color color;
  _CarPainter(this.wheelAngle, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()..color = color;
    final body = RRect.fromLTRBR(0, h * 0.45, w, h * 0.82, const Radius.circular(8));
    canvas.drawRRect(body, paint);
    final cabin = Path()
      ..moveTo(w * 0.20, h * 0.46)
      ..lineTo(w * 0.32, h * 0.10)
      ..lineTo(w * 0.62, h * 0.10)
      ..lineTo(w * 0.80, h * 0.46)
      ..close();
    canvas.drawPath(cabin, paint);
    final glass = Paint()..color = Colors.white.withOpacity(0.75);
    final win1 = Path()
      ..moveTo(w * 0.26, h * 0.42)
      ..lineTo(w * 0.35, h * 0.16)
      ..lineTo(w * 0.46, h * 0.16)
      ..lineTo(w * 0.46, h * 0.42)
      ..close();
    final win2 = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.60, h * 0.16)
      ..lineTo(w * 0.73, h * 0.42)
      ..lineTo(w * 0.50, h * 0.42)
      ..close();
    canvas.drawPath(win1, glass);
    canvas.drawPath(win2, glass);
    canvas.drawCircle(Offset(w - 3, h * 0.58), 2.5,
        Paint()..color = Colors.yellowAccent);
    for (final cx in [w * 0.22, w * 0.76]) {
      _wheel(canvas, Offset(cx, h * 0.82), h * 0.17);
    }
  }

  void _wheel(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF111111));
    canvas.drawCircle(c, r * 0.55, Paint()..color = Colors.grey.shade400);
    final spoke = Paint()
      ..color = const Color(0xFF111111)
      ..strokeWidth = 1.5;
    for (var i = 0; i < 3; i++) {
      final a = wheelAngle + i * math.pi / 3;
      final d = Offset(math.cos(a), math.sin(a)) * (r * 0.55);
      canvas.drawLine(c - d, c + d, spoke);
    }
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.wheelAngle != wheelAngle;
}

class _RoadPainter extends CustomPainter {
  final double t;
  final Color color;
  _RoadPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, size.height - 4), Offset(size.width, size.height - 4),
        Paint()
          ..color = Colors.white24
          ..strokeWidth = 2);
    const dash = 14.0, gap = 12.0, period = dash + gap;
    final y = size.height - 1;
    double x = -((t * period * 8) % period);
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), p);
      x += period;
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.t != t;
}
