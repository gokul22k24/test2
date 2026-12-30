import 'package:material_ui/material_ui.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_card.dart';
import '../common/status_badge.dart';

/// Card representing one wheel position (FL, FR, RL, RR) with live pressure,
/// tread depth bar, wear condition badge, and tap-to-inspect action.
class TyrePositionCard extends StatelessWidget {
  const TyrePositionCard({
    super.key,
    required this.position,
    required this.positionLabel,
    required this.pressureUnit,
    this.tyre,
    this.onTap,
  });

  final String position;
  final String positionLabel;
  final String pressureUnit;
  final TyreModel? tyre;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = tyre;
    final status = context.statusColors;

    final (tone, statusLabel, accent) = switch (t?.healthStatus) {
      TyreHealthStatus.optimal => (BadgeTone.optimal, 'Healthy', status.optimal),
      TyreHealthStatus.caution => (
          BadgeTone.caution,
          'Needs Attention',
          status.caution,
        ),
      TyreHealthStatus.critical => (
          BadgeTone.critical,
          'Critical',
          status.critical,
        ),
      TyreHealthStatus.inspectionRequired => (
          BadgeTone.info,
          'Inspect',
          status.info,
        ),
      null => (BadgeTone.info, 'Not Set', status.info),
    };

    final treadPercent = t != null ? (t.treadLifePercent / 100).clamp(0.0, 1.0) : 0.0;

    return AppCard(
      onTap: onTap,
      borderColor: t?.healthStatus == TyreHealthStatus.critical
          ? status.critical.withValues(alpha: 0.5)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.theme.brightness == Brightness.dark
                      ? AppColors.navy700
                      : AppColors.navy900,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  position,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: AppColors.green400,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: StatusBadge(
                    label: statusLabel,
                    tone: tone,
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            positionLabel,
            style: context.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (t == null) ...[
            Text(
              'No tyre registered',
              style: context.textTheme.titleSmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tap to add details',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.green500,
              ),
            ),
          ] else ...[
            Text(
              t.currentPressurePsi > 0
                  ? UnitFormatter.pressure(
                      t.currentPressurePsi,
                      unit: pressureUnit,
                    )
                  : '--',
              style: context.textTheme.titleLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              'Target ${UnitFormatter.pressure(t.targetPressurePsi, unit: pressureUnit, decimals: 0)}',
              style: context.textTheme.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.xs,
              runSpacing: 2,
              children: [
                Text(
                  'Tread ${UnitFormatter.treadMm(t.currentTreadMm)}',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: context.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  UnitFormatter.treadConditionLabel(t.currentTreadMm),
                  style: context.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: AppRadius.badge,
              child: LinearProgressIndicator(
                value: treadPercent,
                minHeight: 6,
                backgroundColor: context.colorScheme.surfaceContainer,
                color: accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
