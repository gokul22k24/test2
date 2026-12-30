import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';

/// Custom crisp vector illustrations for the 4 TyreTrack onboarding screens.
/// Zero external assets required; renders sharply on every Android DPI.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    super.key,
    required this.type,
    this.size = 240,
  });

  final OnboardingIllustrationType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: switch (type) {
          OnboardingIllustrationType.monitoring => _MonitoringPainter(),
          OnboardingIllustrationType.aiAnalysis => _AiAnalysisPainter(),
          OnboardingIllustrationType.maintenance => _MaintenancePainter(),
          OnboardingIllustrationType.journeySafety => _JourneySafetyPainter(),
        },
      ),
    );
  }
}

enum OnboardingIllustrationType {
  monitoring,
  aiAnalysis,
  maintenance,
  journeySafety,
}

void _drawBaseBackdrop(Canvas canvas, Size size) {
  final center = Offset(size.width / 2, size.height / 2);
  final radius = size.shortestSide * 0.46;

  // Ambient emerald glow
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.green500.withValues(alpha: 0.22),
          AppColors.navy800.withValues(alpha: 0.55),
          AppColors.navy900.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
  );

  // Subtle concentric telemetry rings
  final ringPaint = Paint()
    ..color = AppColors.navy500.withValues(alpha: 0.45)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  canvas.drawCircle(center, radius * 0.92, ringPaint);
  canvas.drawCircle(
    center,
    radius * 0.72,
    ringPaint..color = AppColors.green500.withValues(alpha: 0.22),
  );
}

class _MonitoringPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _drawBaseBackdrop(canvas, size);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // 4 wheels around top-down car body
    final wheelW = size.width * 0.09;
    final wheelH = size.height * 0.17;
    final wheelOffsets = [
      Offset(cx - size.width * 0.21, cy - size.height * 0.18), // FL
      Offset(cx + size.width * 0.21, cy - size.height * 0.18), // FR
      Offset(cx - size.width * 0.21, cy + size.height * 0.18), // RL
      Offset(cx + size.width * 0.21, cy + size.height * 0.18), // RR
    ];

    for (var i = 0; i < wheelOffsets.length; i++) {
      final pos = wheelOffsets[i];
      final isCaution = i == 1;
      final accent = isCaution ? AppColors.warningDark : AppColors.green400;

      // Halo glow around wheel
      canvas.drawCircle(
        pos,
        wheelH * 0.62,
        Paint()..color = accent.withValues(alpha: 0.18),
      );

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: wheelW, height: wheelH),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, Paint()..color = AppColors.navy950);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      // Signal dot beside each wheel
      final dotX = i.isEven ? pos.dx - wheelW * 1.15 : pos.dx + wheelW * 1.15;
      canvas.drawCircle(Offset(dotX, pos.dy), 4.2, Paint()..color = accent);
      canvas.drawLine(
        Offset(i.isEven ? pos.dx - wheelW / 2 : pos.dx + wheelW / 2, pos.dy),
        Offset(dotX, pos.dy),
        Paint()
          ..color = accent.withValues(alpha: 0.65)
          ..strokeWidth = 1.4,
      );
    }

    // Sleek top-down car chassis silhouette
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.32,
        height: size.height * 0.58,
      ),
      Radius.circular(size.width * 0.12),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navy600, AppColors.navy800],
        ).createShader(bodyRect.outerRect),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = AppColors.slate300.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Windshield & rear glass
    final windshield = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy - size.height * 0.09),
        width: size.width * 0.22,
        height: size.height * 0.12,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(windshield, Paint()..color = AppColors.navy950);

    final rearGlass = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + size.height * 0.13),
        width: size.width * 0.20,
        height: size.height * 0.08,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rearGlass, Paint()..color = AppColors.navy950);

    // Center telemetry pulse dot on roof
    canvas.drawCircle(
      Offset(cx, cy + size.height * 0.02),
      6,
      Paint()..color = AppColors.green400,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AiAnalysisPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _drawBaseBackdrop(canvas, size);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Tread surface card
    final treadRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.44,
        height: size.height * 0.56,
      ),
      const Radius.circular(18),
    );
    canvas.drawRRect(treadRect, Paint()..color = AppColors.navy950);
    canvas.drawRRect(
      treadRect,
      Paint()
        ..color = AppColors.navy500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Longitudinal tread grooves
    final groovePaint = Paint()
      ..color = AppColors.slate300.withValues(alpha: 0.28)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final dx in [-0.11, 0.0, 0.11]) {
      final x = cx + size.width * dx;
      canvas.drawLine(
        Offset(x, cy - size.height * 0.21),
        Offset(x, cy + size.height * 0.21),
        groovePaint,
      );
    }

    // Diagonal siping tread blocks
    final sipePaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.18)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = -3; i <= 3; i++) {
      final y = cy + i * size.height * 0.06;
      canvas.drawLine(
        Offset(cx - size.width * 0.17, y - 5),
        Offset(cx - size.width * 0.05, y + 4),
        sipePaint,
      );
      canvas.drawLine(
        Offset(cx + size.width * 0.05, y + 4),
        Offset(cx + size.width * 0.17, y - 5),
        sipePaint,
      );
    }

    // Camera viewfinder corner brackets
    final bracketLen = size.width * 0.085;
    final boxLeft = cx - size.width * 0.30;
    final boxRight = cx + size.width * 0.30;
    final boxTop = cy - size.height * 0.31;
    final boxBottom = cy + size.height * 0.31;

    final bracketPaint = Paint()
      ..color = AppColors.green400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final path = Path()
      // Top-left
      ..moveTo(boxLeft, boxTop + bracketLen)
      ..lineTo(boxLeft, boxTop)
      ..lineTo(boxLeft + bracketLen, boxTop)
      // Top-right
      ..moveTo(boxRight - bracketLen, boxTop)
      ..lineTo(boxRight, boxTop)
      ..lineTo(boxRight, boxTop + bracketLen)
      // Bottom-left
      ..moveTo(boxLeft, boxBottom - bracketLen)
      ..lineTo(boxLeft, boxBottom)
      ..lineTo(boxLeft + bracketLen, boxBottom)
      // Bottom-right
      ..moveTo(boxRight - bracketLen, boxBottom)
      ..lineTo(boxRight, boxBottom)
      ..lineTo(boxRight, boxBottom - bracketLen);
    canvas.drawPath(path, bracketPaint);

    // Horizontal AI scanning laser band
    final scanY = cy - size.height * 0.03;
    canvas.drawRect(
      Rect.fromLTRB(boxLeft + 8, scanY - 14, boxRight - 8, scanY + 14),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.green400.withValues(alpha: 0.0),
            AppColors.green400.withValues(alpha: 0.25),
            AppColors.green400.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromLTRB(boxLeft, scanY - 14, boxRight, scanY + 14),
        ),
    );
    canvas.drawLine(
      Offset(boxLeft + 6, scanY),
      Offset(boxRight - 6, scanY),
      Paint()
        ..color = AppColors.green400
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Detected highlight box on groove
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + size.width * 0.11, cy + size.height * 0.10),
          width: size.width * 0.13,
          height: size.height * 0.11,
        ),
        const Radius.circular(6),
      ),
      Paint()
        ..color = AppColors.warningDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MaintenancePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _drawBaseBackdrop(canvas, size);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // 4 wheels in corners
    final positions = [
      Offset(cx - size.width * 0.22, cy - size.height * 0.20),
      Offset(cx + size.width * 0.22, cy - size.height * 0.20),
      Offset(cx - size.width * 0.22, cy + size.height * 0.20),
      Offset(cx + size.width * 0.22, cy + size.height * 0.20),
    ];

    // Rotation diagonal swap lines
    final swapPaint = Paint()
      ..color = AppColors.green400.withValues(alpha: 0.85)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(positions[0], positions[3], swapPaint);
    canvas.drawLine(positions[1], positions[2], swapPaint);

    // Vertical axle dashed guide lines
    final subtlePaint = Paint()
      ..color = AppColors.slate300.withValues(alpha: 0.35)
      ..strokeWidth = 1.6;
    canvas.drawLine(positions[0], positions[1], subtlePaint);
    canvas.drawLine(positions[2], positions[3], subtlePaint);

    for (final pos in positions) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: pos,
          width: size.width * 0.11,
          height: size.height * 0.18,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(rect, Paint()..color = AppColors.navy950);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawCircle(pos, 5, Paint()..color = AppColors.green400);
    }

    // Center circular sync/rotation hub
    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.14,
      Paint()..color = AppColors.navy900,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.14,
      Paint()
        ..color = AppColors.green400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Curved sync arrows inside center hub
    final arcRect = Rect.fromCircle(
      center: Offset(cx, cy),
      radius: size.shortestSide * 0.075,
    );
    final arcPaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;
    canvas.drawArc(arcRect, -math.pi * 0.75, math.pi * 0.7, false, arcPaint);
    canvas.drawArc(arcRect, math.pi * 0.25, math.pi * 0.7, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _JourneySafetyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _drawBaseBackdrop(canvas, size);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Horizon highway perspective
    final horizonY = cy + size.height * 0.06;
    final roadBottomY = cy + size.height * 0.36;

    final roadPath = Path()
      ..moveTo(cx - size.width * 0.05, horizonY)
      ..lineTo(cx + size.width * 0.05, horizonY)
      ..lineTo(cx + size.width * 0.33, roadBottomY)
      ..lineTo(cx - size.width * 0.33, roadBottomY)
      ..close();

    canvas.drawPath(
      roadPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.navy700,
            AppColors.navy950,
          ],
        ).createShader(Rect.fromLTRB(0, horizonY, size.width, roadBottomY)),
    );

    // Road lane edge glow lines
    final edgePaint = Paint()
      ..color = AppColors.green400.withValues(alpha: 0.75)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - size.width * 0.05, horizonY),
      Offset(cx - size.width * 0.33, roadBottomY),
      edgePaint,
    );
    canvas.drawLine(
      Offset(cx + size.width * 0.05, horizonY),
      Offset(cx + size.width * 0.33, roadBottomY),
      edgePaint,
    );

    // Dashed center line
    final dashPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.7)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final t1 = 0.12 + i * 0.23;
      final t2 = t1 + 0.11;
      canvas.drawLine(
        Offset(cx, horizonY + (roadBottomY - horizonY) * t1),
        Offset(cx, horizonY + (roadBottomY - horizonY) * t2),
        dashPaint,
      );
    }

    // Floating emerald safety shield above horizon
    final shieldCenterY = cy - size.height * 0.12;
    final sw = size.width * 0.28;
    final sh = size.height * 0.32;
    final shield = Path()
      ..moveTo(cx, shieldCenterY - sh * 0.5)
      ..lineTo(cx + sw * 0.5, shieldCenterY - sh * 0.28)
      ..quadraticBezierTo(
        cx + sw * 0.5,
        shieldCenterY + sh * 0.22,
        cx,
        shieldCenterY + sh * 0.5,
      )
      ..quadraticBezierTo(
        cx - sw * 0.5,
        shieldCenterY + sh * 0.22,
        cx - sw * 0.5,
        shieldCenterY - sh * 0.28,
      )
      ..close();

    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.green500, AppColors.green700],
        ).createShader(
          Rect.fromCenter(
            center: Offset(cx, shieldCenterY),
            width: sw,
            height: sh,
          ),
        ),
    );
    canvas.drawPath(
      shield,
      Paint()
        ..color = AppColors.green400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Checkmark inside shield
    final check = Path()
      ..moveTo(cx - sw * 0.18, shieldCenterY + sh * 0.02)
      ..lineTo(cx - sw * 0.03, shieldCenterY + sh * 0.16)
      ..lineTo(cx + sw * 0.22, shieldCenterY - sh * 0.12);
    canvas.drawPath(
      check,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
