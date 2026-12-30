import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';

/// Custom vector brand emblem combining a precision vehicle tyre tread,
/// digital telemetry nodes, and an emerald scanning arc.
///
/// Reused across Splash, Onboarding, Auth, and Dashboard for cohesive branding.
class TyreTrackLogo extends StatelessWidget {
  const TyreTrackLogo({
    super.key,
    this.size = 96,
    this.rotationRadians = 0,
    this.scanProgress,
    this.showGlow = true,
  });

  final double size;
  final double rotationRadians;

  /// Optional 0.0–1.0 value driving the radar/telemetry scan arc.
  final double? scanProgress;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TyreTrackLogoPainter(
          rotationRadians: rotationRadians,
          scanProgress: scanProgress,
          showGlow: showGlow,
        ),
      ),
    );
  }
}

class _TyreTrackLogoPainter extends CustomPainter {
  _TyreTrackLogoPainter({
    required this.rotationRadians,
    required this.scanProgress,
    required this.showGlow,
  });

  final double rotationRadians;
  final double? scanProgress;
  final bool showGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;

    // Soft ambient emerald halo behind the tyre emblem
    if (showGlow) {
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.green500.withValues(alpha: 0.28),
            AppColors.green500.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.15));
      canvas.drawCircle(center, radius * 1.15, glowPaint);
    }

    // Outer telemetry scan ring
    if (scanProgress != null) {
      final scanRadius = radius * 0.98;
      final trackPaint = Paint()
        ..color = AppColors.navy500.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.032;
      canvas.drawCircle(center, scanRadius, trackPaint);

      final startAngle = (scanProgress! * 2 * math.pi) - (math.pi / 2);
      final sweepPaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 1.1,
          colors: [
            AppColors.green400.withValues(alpha: 0.0),
            AppColors.green500.withValues(alpha: 0.75),
            AppColors.green400,
          ],
          transform: GradientRotation(startAngle),
        ).createShader(Rect.fromCircle(center: center, radius: scanRadius))
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * 0.048;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: scanRadius),
        startAngle,
        math.pi * 0.78,
        false,
        sweepPaint,
      );
    }

    // Rotating tyre body
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotationRadians);

    final tyreOuter = radius * 0.84;
    final tyreInner = radius * 0.54;

    // Dark navy tyre sidewall
    final sidewallPaint = Paint()
      ..color = AppColors.navy800
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, tyreOuter, sidewallPaint);

    // Metallic rim outline
    final outerBorder = Paint()
      ..color = AppColors.slate300.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.025;
    canvas.drawCircle(Offset.zero, tyreOuter, outerBorder);

    // Segmented tread lugs around outer circumference
    const treadCount = 16;
    final treadPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * 0.068;

    final treadAccentPaint = Paint()
      ..color = AppColors.green400
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * 0.068;

    for (var i = 0; i < treadCount; i++) {
      final angle = (i / treadCount) * 2 * math.pi;
      final isAccent = i % 4 == 0;
      final start = Offset(
        math.cos(angle) * (tyreOuter - radius * 0.14),
        math.sin(angle) * (tyreOuter - radius * 0.14),
      );
      final end = Offset(
        math.cos(angle + 0.09) * (tyreOuter - radius * 0.03),
        math.sin(angle + 0.09) * (tyreOuter - radius * 0.03),
      );
      canvas.drawLine(start, end, isAccent ? treadAccentPaint : treadPaint);
    }

    // Inner digital alloy rim
    final rimBg = Paint()
      ..color = AppColors.navy950
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, tyreInner, rimBg);

    final rimRing = Paint()
      ..color = AppColors.green500.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.038;
    canvas.drawCircle(Offset.zero, tyreInner, rimRing);

    // 5 futuristic geometric alloy spokes
    final spokePaint = Paint()
      ..color = AppColors.slate200.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * 0.052;
    for (var i = 0; i < 5; i++) {
      final angle = (i / 5) * 2 * math.pi - (math.pi / 2);
      final p1 = Offset(
        math.cos(angle) * (radius * 0.18),
        math.sin(angle) * (radius * 0.18),
      );
      final p2 = Offset(
        math.cos(angle) * (tyreInner - radius * 0.07),
        math.sin(angle) * (tyreInner - radius * 0.07),
      );
      canvas.drawLine(p1, p2, spokePaint);
    }

    canvas.restore();

    // Central digital health hub (stationary emerald pulse core)
    final hubOuter = Paint()
      ..color = AppColors.navy900
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.21, hubOuter);

    final hubStroke = Paint()
      ..color = AppColors.green400
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.03;
    canvas.drawCircle(center, radius * 0.19, hubStroke);

    // Minimal digital "T" / sensor pulse dot in center
    final coreDot = Paint()
      ..color = AppColors.green400
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.085, coreDot);
  }

  @override
  bool shouldRepaint(covariant _TyreTrackLogoPainter oldDelegate) {
    return oldDelegate.rotationRadians != rotationRadians ||
        oldDelegate.scanProgress != scanProgress ||
        oldDelegate.showGlow != showGlow;
  }
}

/// Horizontal TyreTrack lockup combining the emblem and bold brand wordmark.
class TyreTrackBrandMark extends StatelessWidget {
  const TyreTrackBrandMark({
    super.key,
    this.logoSize = 36,
    this.fontSize = 20,
    this.textColor,
  });

  final double logoSize;
  final double fontSize;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final fg = textColor ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TyreTrackLogo(size: logoSize, showGlow: false),
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Tyre',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: fg,
                ),
              ),
              TextSpan(
                text: 'Track',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: AppColors.green500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
