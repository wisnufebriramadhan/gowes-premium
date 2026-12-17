import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Animasi sepeda untuk layar rekaman.
/// Roda berputar dan garis jalan bergerak. Animasi berhenti saat dijeda.
class CyclingAnimation extends StatefulWidget {
  const CyclingAnimation({
    super.key,
    required this.speedMps,
    required this.active,
    this.width = 44,
    this.color = AppColors.lime,
  });

  /// Kecepatan saat ini (m/s). Dipakai untuk mengatur cepatnya roda berputar.
  final double speedMps;

  /// True saat rekaman berjalan. False saat dijeda.
  final bool active;

  final double width;
  final Color color;

  @override
  State<CyclingAnimation> createState() => _CyclingAnimationState();
}

class _CyclingAnimationState extends State<CyclingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant CyclingAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _seconds =>
      (_controller.lastElapsedDuration ?? Duration.zero).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget build(BuildContext context) {
    final height = widget.width * 0.62;
    return SizedBox(
      width: widget.width,
      height: height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final seconds = _seconds;
          final speed = widget.speedMps.clamp(0.0, 15.0);
          final wheelAngle = seconds * (4.2 + speed * 0.55);
          final roadShift = seconds * (0.5 + speed * 0.05);
          final bob = math.sin(seconds * 7.0) * 0.010;
          return CustomPaint(
            painter: _CyclingPainter(
              wheelAngle: wheelAngle,
              roadShift: roadShift,
              bob: bob,
              color: widget.color,
              active: widget.active,
            ),
          );
        },
      ),
    );
  }
}

class _CyclingPainter extends CustomPainter {
  const _CyclingPainter({
    required this.wheelAngle,
    required this.roadShift,
    required this.bob,
    required this.color,
    required this.active,
  });

  final double wheelAngle;
  final double roadShift;
  final double bob;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: active ? 0.32 : 0.14)
      ..strokeWidth = math.max(1.0, w * 0.035)
      ..strokeCap = StrokeCap.round;
    final roadY = h - w * 0.025;
    const dashCount = 4;
    final spacing = w / dashCount;
    final dashLength = spacing * 0.42;
    final shift = (roadShift % 1.0) * spacing;
    for (var i = -1; i < dashCount + 1; i++) {
      final x = i * spacing - shift;
      canvas.drawLine(
        Offset(x, roadY),
        Offset(x + dashLength, roadY),
        roadPaint,
      );
    }

    // Sepeda: digambar dalam koordinat 1.0 x 0.62, lalu diskalakan.
    canvas.save();
    canvas.translate(0, bob * w * 2.0);
    final unit = w;
    final bikeColor = active ? color : color.withValues(alpha: 0.55);
    final framePaint = Paint()
      ..color = bikeColor
      ..strokeWidth = unit * 0.052
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    Offset p(double x, double y) => Offset(x * unit, (y + 0.02) * unit);

    void frame(Offset a, Offset b, [double? widthFactor]) {
      final paint = widthFactor == null
          ? framePaint
          : (Paint()
            ..color = bikeColor
            ..strokeWidth = unit * widthFactor
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke);
      canvas.drawLine(a, b, paint);
    }

    const rear = Offset(0.235, 0.365);
    const front = Offset(0.765, 0.365);
    const bb = Offset(0.475, 0.365);
    const seat = Offset(0.405, 0.115);
    const headTop = Offset(0.675, 0.115);
    const headBot = Offset(0.695, 0.165);
    const wheelR = 0.165;

    final hubPaint = Paint()..color = bikeColor;
    final rimPaint = Paint()
      ..color = bikeColor
      ..strokeWidth = unit * 0.052
      ..style = PaintingStyle.stroke;

    for (final c in <Offset>[rear, front]) {
      final center = p(c.dx, c.dy);
      canvas.drawCircle(center, wheelR * unit, rimPaint);
      // Jari-jari berputar.
      final spokePaint = Paint()
        ..color = bikeColor
        ..strokeWidth = unit * 0.022
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final ang = wheelAngle + i * math.pi / 3;
        final dx = math.cos(ang) * wheelR * 0.68 * unit;
        final dy = math.sin(ang) * wheelR * 0.68 * unit;
        canvas.drawLine(
          Offset(center.dx - dx, center.dy - dy),
          Offset(center.dx + dx, center.dy + dy),
          spokePaint,
        );
      }
      canvas.drawCircle(center, unit * 0.026, hubPaint);
    }

    // Rangka.
    frame(p(rear.dx, rear.dy), p(bb.dx, bb.dy));
    frame(p(bb.dx, bb.dy), p(seat.dx, seat.dy));
    frame(p(seat.dx, seat.dy), p(headTop.dx, headTop.dy));
    frame(p(seat.dx, seat.dy), p(rear.dx, rear.dy));
    frame(p(bb.dx, bb.dy), p(headBot.dx, headBot.dy));
    frame(p(headTop.dx, headTop.dy), p(headBot.dx, headBot.dy));
    frame(p(headBot.dx, headBot.dy), p(front.dx, front.dy));
    // Setang.
    frame(p(headTop.dx, headTop.dy), p(0.71, 0.065));
    frame(p(0.71, 0.065), p(0.765, 0.065));
    frame(p(0.765, 0.065), p(0.778, 0.105));
    // Sadel.
    frame(p(0.365, 0.088), p(0.47, 0.088), 0.065);
    // Gir.
    canvas.drawCircle(p(bb.dx, bb.dy), unit * 0.052, rimPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CyclingPainter oldDelegate) =>
      oldDelegate.wheelAngle != wheelAngle ||
      oldDelegate.roadShift != roadShift ||
      oldDelegate.bob != bob ||
      oldDelegate.color != color ||
      oldDelegate.active != active;
}
