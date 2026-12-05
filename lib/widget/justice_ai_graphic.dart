import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class JusticeAIGraphic extends StatefulWidget {
  final double size;
  final Color? accentColor;

  const JusticeAIGraphic({
    super.key,
    this.size = 280,
    this.accentColor,
  });

  @override
  State<JusticeAIGraphic> createState() => _JusticeAIGraphicState();
}

class _JusticeAIGraphicState extends State<JusticeAIGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.accentColor ?? AppTheme.accentCyan;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _JusticeAIHologramPainter(
              progress: _controller.value,
              accentColor: activeColor,
            ),
          );
        },
      ),
    );
  }
}

class _JusticeAIHologramPainter extends CustomPainter {
  final double progress;
  final Color accentColor;

  _JusticeAIHologramPainter({
    required this.progress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    final twoPi = 2 * math.pi;
    final angle = progress * twoPi;

    _drawAmbientCore(canvas, center, w);
    _drawHudRingsAndNodes(canvas, center, w, angle);
    _drawFloatingParticles(canvas, center, w, angle);
    _drawAnimatedGoldenScales(canvas, size, angle);
  }

  void _drawAmbientCore(Canvas canvas, Offset center, double w) {
    final pulse = 0.92 + 0.08 * math.sin(progress * 4 * math.pi);
    final radius = w * 0.44 * pulse;

    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.22),
          const Color(0xFFD4AF37).withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, corePaint);

    final pulseWaveRadius = w * (0.18 + 0.26 * ((progress * 2) % 1.0));
    final pulseWaveAlpha = (1.0 - ((progress * 2) % 1.0)).clamp(0.0, 1.0) * 0.28;
    final pulseRingPaint = Paint()
      ..color = accentColor.withValues(alpha: pulseWaveAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, pulseWaveRadius, pulseRingPaint);
  }

  void _drawHudRingsAndNodes(
    Canvas canvas,
    Offset center,
    double w,
    double angle,
  ) {
    final outerRadius = w * 0.42;
    final midRadius = w * 0.34;
    final innerRadius = w * 0.25;

    final baseRingPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, outerRadius, baseRingPaint);
    canvas.drawCircle(center, midRadius, baseRingPaint);

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final outerArcPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          Colors.transparent,
          accentColor.withValues(alpha: 0.65),
          const Color(0xFFD4AF37).withValues(alpha: 0.75),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.85, 1.0],
        transform: GradientRotation(angle),
      ).createShader(outerRect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;

    for (int i = 0; i < 3; i++) {
      final start = angle + (i * 2 * math.pi / 3);
      canvas.drawArc(outerRect, start, 1.15, false, outerArcPaint);
    }

    final midRect = Rect.fromCircle(center: center, radius: midRadius);
    final midArcPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;

    for (int i = 0; i < 12; i++) {
      final start = -angle * 0.8 + (i * 2 * math.pi / 12);
      canvas.drawArc(midRect, start, 0.22, false, midArcPaint);
    }

    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final innerArcPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawArc(innerRect, angle * 1.3, 1.8, false, innerArcPaint);
    canvas.drawArc(innerRect, angle * 1.3 + math.pi, 1.8, false, innerArcPaint);

    for (int i = 0; i < 4; i++) {
      final nodeAngle = angle * (i.isEven ? 1.0 : -0.8) + (i * math.pi / 2);
      final r = i.isEven ? outerRadius : midRadius;
      final nodePos = Offset(
        center.dx + r * math.cos(nodeAngle),
        center.dy + r * math.sin(nodeAngle),
      );
      final nodeColor = i.isEven ? accentColor : const Color(0xFFD4AF37);

      canvas.drawCircle(
        nodePos,
        6.5,
        Paint()
          ..color = nodeColor.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        nodePos,
        2.8,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawFloatingParticles(
    Canvas canvas,
    Offset center,
    double w,
    double angle,
  ) {
    for (int i = 0; i < 10; i++) {
      final seed = i * 1.37;
      final orbitR = w * (0.16 + (i % 5) * 0.055);
      final theta = seed * 3.1 + angle * (0.4 + (i % 3) * 0.25);
      final dy = math.sin(angle * 2 + seed) * 6.0;
      final pos = Offset(
        center.dx + orbitR * math.cos(theta),
        center.dy + orbitR * math.sin(theta) * 0.75 + dy,
      );
      final alpha = (0.35 + 0.45 * math.sin(angle * 2 + seed)).clamp(0.1, 0.85);
      final color = i % 2 == 0 ? accentColor : const Color(0xFFFFD166);

      canvas.drawCircle(
        pos,
        2.0 + (i % 2) * 0.8,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  void _drawAnimatedGoldenScales(Canvas canvas, Size size, double angle) {
    final w = size.width;
    final h = size.height;
    final centerX = w * 0.5;
    final floatY = math.sin(angle) * 4.0;

    final goldGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFF3B0),
        Color(0xFFE6C259),
        Color(0xFFD4AF37),
        Color(0xFF9E7418),
      ],
      stops: [0.0, 0.35, 0.7, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final goldFill = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.fill;

    final goldGlow = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final baseBottomY = h * 0.81 + floatY;
    final topPivotY = h * 0.26 + floatY;

    final platformGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.45),
          const Color(0xFFD4AF37).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(centerX, baseBottomY + 4),
          width: w * 0.46,
          height: 22,
        ),
      );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, baseBottomY + 4),
        width: w * 0.44,
        height: 16,
      ),
      platformGlow,
    );

    final pedestalOuter = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centerX, baseBottomY),
        width: w * 0.30,
        height: 8,
      ),
      const Radius.circular(4),
    );
    final pedestalMid = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centerX, baseBottomY - 7),
        width: w * 0.22,
        height: 7,
      ),
      const Radius.circular(3.5),
    );
    final pedestalTop = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centerX, baseBottomY - 13),
        width: w * 0.14,
        height: 6,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(pedestalOuter, goldFill);
    canvas.drawRRect(pedestalMid, goldFill);
    canvas.drawRRect(pedestalTop, goldFill);

    final pillarRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        centerX - 4.5,
        topPivotY - 8,
        centerX + 4.5,
        baseBottomY - 14,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(pillarRect, goldGlow);
    canvas.drawRRect(pillarRect, goldFill);

    final pillarCorePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(centerX, topPivotY),
      Offset(centerX, baseBottomY - 16),
      pillarCorePaint,
    );

    for (final ringFactor in [0.38, 0.54, 0.68]) {
      final ry = h * ringFactor + floatY;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(centerX, ry), width: 15, height: 4.5),
          const Radius.circular(2.5),
        ),
        goldFill,
      );
    }

    final crownPath = Path()
      ..moveTo(centerX, topPivotY - 26)
      ..lineTo(centerX - 8, topPivotY - 14)
      ..lineTo(centerX, topPivotY - 5)
      ..lineTo(centerX + 8, topPivotY - 14)
      ..close();
    canvas.drawPath(crownPath, goldGlow);
    canvas.drawPath(crownPath, goldFill);

    final tilt = math.sin(angle) * 0.085;
    final armLen = w * 0.29;

    final leftTip = Offset(
      centerX - armLen * math.cos(tilt),
      topPivotY + armLen * math.sin(tilt),
    );
    final rightTip = Offset(
      centerX + armLen * math.cos(tilt),
      topPivotY - armLen * math.sin(tilt),
    );

    final beamPath = Path()
      ..moveTo(leftTip.dx, leftTip.dy)
      ..quadraticBezierTo(
        centerX - armLen * 0.45,
        topPivotY - 12 + (armLen * 0.45 * math.sin(tilt)),
        centerX,
        topPivotY,
      )
      ..quadraticBezierTo(
        centerX + armLen * 0.45,
        topPivotY - 12 - (armLen * 0.45 * math.sin(tilt)),
        rightTip.dx,
        rightTip.dy,
      );

    final beamStroke = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5.2;

    canvas.drawPath(beamPath, goldGlow);
    canvas.drawPath(beamPath, beamStroke);

    canvas.drawCircle(
      Offset(centerX, topPivotY),
      8.5,
      Paint()
        ..color = accentColor.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(Offset(centerX, topPivotY), 7.5, goldFill);
    canvas.drawCircle(
      Offset(centerX, topPivotY),
      3.2,
      Paint()..color = Colors.white,
    );

    _drawScalePan(
      canvas: canvas,
      tip: leftTip,
      panWidth: w * 0.20,
      chainDrop: h * 0.22,
      goldFill: goldFill,
      goldGlow: goldGlow,
      goldGradient: goldGradient,
    );

    _drawScalePan(
      canvas: canvas,
      tip: rightTip,
      panWidth: w * 0.20,
      chainDrop: h * 0.22,
      goldFill: goldFill,
      goldGlow: goldGlow,
      goldGradient: goldGradient,
    );
  }

  void _drawScalePan({
    required Canvas canvas,
    required Offset tip,
    required double panWidth,
    required double chainDrop,
    required Paint goldFill,
    required Paint goldGlow,
    required Shader goldGradient,
  }) {
    canvas.drawCircle(tip, 4.0, goldFill);

    final panY = tip.dy + chainDrop;
    final halfW = panWidth * 0.5;

    final chainPaint = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65;

    canvas.drawLine(tip, Offset(tip.dx - halfW * 0.88, panY), chainPaint);
    canvas.drawLine(tip, Offset(tip.dx, panY - 1), chainPaint);
    canvas.drawLine(tip, Offset(tip.dx + halfW * 0.88, panY), chainPaint);

    final holoCone = Path()
      ..moveTo(tip.dx, tip.dy + 4)
      ..lineTo(tip.dx - halfW * 0.85, panY)
      ..lineTo(tip.dx + halfW * 0.85, panY)
      ..close();
    canvas.drawPath(
      holoCone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0.02),
            accentColor.withValues(alpha: 0.14),
          ],
        ).createShader(
          Rect.fromLTRB(tip.dx - halfW, tip.dy, tip.dx + halfW, panY),
        ),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tip.dx, panY + 5),
        width: panWidth * 1.15,
        height: 14,
      ),
      Paint()
        ..color = accentColor.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final panBowl = Path()
      ..moveTo(tip.dx - halfW, panY)
      ..quadraticBezierTo(tip.dx, panY + 18, tip.dx + halfW, panY)
      ..lineTo(tip.dx + halfW * 0.92, panY - 2)
      ..quadraticBezierTo(tip.dx, panY + 4, tip.dx - halfW * 0.92, panY - 2)
      ..close();

    canvas.drawPath(panBowl, goldGlow);
    canvas.drawPath(panBowl, goldFill);

    canvas.drawLine(
      Offset(tip.dx - halfW * 0.95, panY - 1),
      Offset(tip.dx + halfW * 0.95, panY - 1),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _JusticeAIHologramPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}
