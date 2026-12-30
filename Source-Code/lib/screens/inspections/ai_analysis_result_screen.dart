import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/telemetry_models.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Displays AI tread/damage observations, bounding box overlays on the photo,
/// confidence score, critical safety warnings, and recommended next steps.
class AiAnalysisResultScreen extends StatelessWidget {
  const AiAnalysisResultScreen({
    super.key,
    required this.result,
    this.localBytes,
  });

  final AiAnalysisResult result;
  final Uint8List? localBytes;

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final confidencePct = (result.confidenceScore * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('AI Analysis Result')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (result.isCriticalSafetyRisk) ...[
                  AppCard(
                    backgroundColor: status.criticalContainer,
                    borderColor: status.critical,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.dangerous_rounded, color: status.critical),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Critical Safety Warning',
                                style: context.textTheme.titleSmall?.copyWith(
                                  color: status.critical,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                result.safetyWarning.isNotEmpty
                                    ? result.safetyWarning
                                    : 'Possible bulge, major cut, or severe damage detected. '
                                        'Avoid unnecessary driving and get a professional inspection.',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: status.critical,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Uploaded image + bounding box overlays
                AppCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: AppRadius.card,
                    child: AspectRatio(
                      aspectRatio: 1.2,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (localBytes != null)
                            Image.memory(localBytes!, fit: BoxFit.cover)
                          else if (result.imageUrl.isNotEmpty)
                            Image.network(
                              result.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            )
                          else
                            const Center(
                              child: Icon(Icons.image_not_supported_outlined),
                            ),
                          CustomPaint(
                            painter: _DamageBboxPainter(result.detectedDamage),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              result.treadObservation,
                              style: context.textTheme.headlineSmall,
                            ),
                          ),
                          StatusBadge(
                            label: '$confidencePct% confidence',
                            tone: result.isCriticalSafetyRisk
                                ? BadgeTone.critical
                                : result.isQualityRejected
                                    ? BadgeTone.caution
                                    : BadgeTone.optimal,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(
                        value: result.confidenceScore.clamp(0.0, 1.0),
                        minHeight: 7,
                        borderRadius: AppRadius.badge,
                        backgroundColor: context.colorScheme.surfaceContainer,
                        color: result.isCriticalSafetyRisk
                            ? status.critical
                            : AppColors.green500,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Wear pattern: ${result.wearPattern.replaceAll('_', ' ')} • '
                        'Model: ${result.modelVersion}',
                        style: context.textTheme.bodySmall,
                      ),
                      if (result.qualityReason != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          result.qualityReason!,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: status.caution,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detected Observations (${result.detectedDamage.length})',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (result.detectedDamage.isEmpty)
                        Text(
                          'No visible structural damage regions flagged.',
                          style: context.textTheme.bodySmall,
                        )
                      else
                        for (final d in result.detectedDamage)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Icon(
                              Icons.warning_amber_rounded,
                              color: d.severity == 'critical' ||
                                      d.severity == 'high'
                                  ? status.critical
                                  : status.caution,
                            ),
                            title: Text(
                              AiDamageFinding.formatCategory(d.type),
                              style: context.textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              'AI prediction (${(d.confidence * 100).round()}% confidence) — verify physically',
                              style: context.textTheme.bodySmall,
                            ),
                            trailing: StatusBadge(
                              label: d.severity.toUpperCase(),
                              tone: d.severity == 'critical' ||
                                      d.severity == 'high'
                                  ? BadgeTone.critical
                                  : BadgeTone.caution,
                              compact: true,
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (result.recommendations.isNotEmpty) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recommended Next Steps',
                          style: context.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final rec in result.recommendations)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: AppColors.green500,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    rec,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                AppCard(
                  backgroundColor: context.colorScheme.surfaceContainerLow,
                  child: Text(
                    result.disclaimer,
                    style: context.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DamageBboxPainter extends CustomPainter {
  _DamageBboxPainter(this.findings);

  final List<AiDamageFinding> findings;

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in findings) {
      final box = f.bbox;
      if (box == null || box.length != 4) continue;
      final rect = Rect.fromLTWH(
        box[0] * size.width,
        box[1] * size.height,
        box[2] * size.width,
        box[3] * size.height,
      );
      final color = f.severity == 'critical' || f.severity == 'high'
          ? AppColors.dangerDark
          : AppColors.warningDark;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DamageBboxPainter oldDelegate) =>
      oldDelegate.findings != findings;
}
