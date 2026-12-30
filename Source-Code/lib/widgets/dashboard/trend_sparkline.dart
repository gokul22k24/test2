import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';

/// Clean custom-painted line chart for historical pressure or tread depth trends.
class TrendSparkline extends StatelessWidget {
  const TrendSparkline({
    super.key,
    required this.values,
    this.referenceValue,
    this.accentColor = AppColors.green500,
    this.height = 110,
    this.unit = '',
  });

  /// Chronological list of values (oldest -> newest).
  final List<double> values;
  final double? referenceValue;
  final Color accentColor;
  final double height;
  final String unit;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No historical readings yet',
            style: context.textTheme.bodySmall,
          ),
        ),
      );
    }

    final latest = values.last;
    final first = values.first;
    final delta = latest - first;
    final deltaText = delta == 0
        ? 'No change'
        : '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)}$unit';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Latest: ${latest.toStringAsFixed(1)}$unit',
              style: context.textTheme.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              'Trend: $deltaText',
              style: context.textTheme.labelSmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _SparklinePainter(
              values: values,
              referenceValue: referenceValue,
              accentColor: accentColor,
              gridColor: context.statusColors.cardBorder,
            ),
          ),
        ),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.referenceValue,
    required this.accentColor,
    required this.gridColor,
  });

  final List<double> values;
  final double? referenceValue;
  final Color accentColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [
      ...values,
      if (referenceValue != null && referenceValue! > 0) referenceValue!,
    ];
    var minVal = all.reduce((a, b) => a < b ? a : b);
    var maxVal = all.reduce((a, b) => a > b ? a : b);
    if ((maxVal - minVal).abs() < 0.5) {
      minVal -= 1;
      maxVal += 1;
    } else {
      final pad = (maxVal - minVal) * 0.15;
      minVal -= pad;
      maxVal += pad;
    }

    double mapY(double v) {
      final ratio = (v - minVal) / (maxVal - minVal);
      return size.height - (ratio * (size.height - 16)) - 8;
    }

    // Dashed horizontal target line
    if (referenceValue != null && referenceValue! > 0) {
      final ry = mapY(referenceValue!);
      final targetPaint = Paint()
        ..color = gridColor
        ..strokeWidth = 1.4;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, ry), Offset((x + 5).clamp(0, size.width), ry), targetPaint);
      }
    }

    final points = <Offset>[];
    if (values.length == 1) {
      points.add(Offset(size.width / 2, mapY(values.first)));
    } else {
      final stepX = size.width / (values.length - 1);
      for (var i = 0; i < values.length; i++) {
        points.add(Offset(i * stepX, mapY(values[i])));
      }
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: 0.25),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (final p in points) {
      canvas.drawCircle(p, 4.2, Paint()..color = accentColor);
      canvas.drawCircle(p, 2.0, Paint()..color = AppColors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.referenceValue != referenceValue ||
        oldDelegate.accentColor != accentColor;
  }
}
