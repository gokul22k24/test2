import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';

/// Animated circular health gauge displaying overall tyre condition (0–100).
class HealthScoreGauge extends StatelessWidget {
  const HealthScoreGauge({
    super.key,
    required this.score,
    this.size = 124,
    this.strokeWidth = 10,
  });

  final int score;
  final double size;
  final double strokeWidth;

  Color _accentFor(int value) {
    if (value >= 75) return AppColors.green400;
    if (value >= 45) return AppColors.warningDark;
    return AppColors.dangerDark;
  }

  String _labelFor(int value) {
    if (value >= 75) return 'Optimal';
    if (value >= 45) return 'Fair';
    return 'Attention';
  }

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0, 100);
    final accent = _accentFor(clamped);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped / 100),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        final displayScore = (progress * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _GaugePainter(
              progress: progress,
              color: accent,
              trackColor: AppColors.navy600.withValues(alpha: 0.75),
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$displayScore',
                    style: TextStyle(
                      fontSize: size * 0.27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: AppColors.white,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _labelFor(clamped),
                    style: TextStyle(
                      fontSize: size * 0.095,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // 270-degree cockpit sweep starting bottom-left
    const startAngle = math.pi * 0.75;
    const sweepMax = math.pi * 1.5;

    canvas.drawArc(rect, startAngle, sweepMax, false, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepMax * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
