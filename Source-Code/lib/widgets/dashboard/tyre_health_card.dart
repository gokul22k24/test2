import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_card.dart';
import '../common/status_badge.dart';

/// Detailed health monitoring card showing pressure & tread depth separately,
/// wear percentage, last inspection date, installation date, and clear
/// Healthy / Needs Attention / Critical / Inspection Required indicators.
class TyreHealthCard extends StatelessWidget {
  const TyreHealthCard({
    super.key,
    required this.position,
    required this.positionLabel,
    required this.pressureUnit,
    this.tyre,
    this.onTap,
    this.onLogPressure,
    this.onEdit,
  });

  final String position;
  final String positionLabel;
  final String pressureUnit;
  final TyreModel? tyre;
  final VoidCallback? onTap;
  final VoidCallback? onLogPressure;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final t = tyre;
    final status = context.statusColors;

    final (tone, label, accent) = switch (t?.healthStatus) {
      TyreHealthStatus.optimal => (
          BadgeTone.optimal,
          'Healthy',
          status.optimal,
        ),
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
          BadgeTone.caution,
          'Inspection Required',
          status.caution,
        ),
      null => (BadgeTone.info, 'Not Registered', status.info),
    };

    final borderColor = switch (t?.healthStatus) {
      TyreHealthStatus.critical => status.critical.withValues(alpha: 0.65),
      TyreHealthStatus.inspectionRequired => status.caution.withValues(alpha: 0.65),
      TyreHealthStatus.caution => status.caution.withValues(alpha: 0.45),
      _ => null,
    };

    return AppCard(
      onTap: onTap,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: position + overall condition badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: StatusBadge(
                    label: label,
                    tone: tone,
                    icon: switch (t?.healthStatus) {
                      TyreHealthStatus.optimal => Icons.check_circle_rounded,
                      TyreHealthStatus.critical => Icons.dangerous_rounded,
                      TyreHealthStatus.caution ||
                      TyreHealthStatus.inspectionRequired =>
                        Icons.warning_amber_rounded,
                      null => Icons.add_circle_outline_rounded,
                    },
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (t == null) ...[
            Text(positionLabel, style: context.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'No tyre registered at this position. Tap to register.',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.green600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            Text(
              '${t.brand} ${t.model}'.trim(),
              style: context.textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '$positionLabel${t.sizeSpec.isNotEmpty ? ' • ${t.sizeSpec}' : ''}',
              style: context.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.md),

            // Separate Pressure & Tread Depth panels
            Row(
              children: [
                Expanded(
                  child: _SubMetricBox(
                    icon: Icons.speed_rounded,
                    title: 'Pressure',
                    value: t.hasPressureReading
                        ? UnitFormatter.pressure(
                            t.currentPressurePsi,
                            unit: pressureUnit,
                          )
                        : 'Not recorded',
                    subValue:
                        'Target ${UnitFormatter.pressure(t.targetPressurePsi, unit: pressureUnit, decimals: 0)}',
                    accentColor: _pressureColor(t, status),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SubMetricBox(
                    icon: Icons.layers_outlined,
                    title: 'Tread Depth',
                    value: t.hasTreadReading
                        ? UnitFormatter.treadMm(t.currentTreadMm)
                        : 'Not measured',
                    subValue: t.hasTreadReading
                        ? '${t.wearPercent.toStringAsFixed(0)}% worn'
                        : 'Inspect needed',
                    accentColor: _treadColor(t, status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Wear bar
            if (t.hasTreadReading) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Remaining Tread Life',
                    style: context.textTheme.labelSmall,
                  ),
                  Text(
                    '${t.treadLifePercent.toStringAsFixed(0)}%',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: _treadColor(t, status),
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: AppRadius.badge,
                child: LinearProgressIndicator(
                  value: (t.treadLifePercent / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: context.colorScheme.surfaceContainer,
                  color: _treadColor(t, status),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Dates metadata
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: 4,
              children: [
                Text(
                  'Last check: ${t.lastCheckedAt != null ? DateFormat('d MMM y').format(t.lastCheckedAt!) : 'Never'}',
                  style: context.textTheme.bodySmall,
                ),
                Text(
                  'Installed: ${t.installedAt != null ? DateFormat('d MMM y').format(t.installedAt!) : 'Not set'}',
                  style: context.textTheme.bodySmall,
                ),
              ],
            ),

            if (t.needsInspection) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: status.cautionContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: status.caution),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        !t.hasPressureReading
                            ? 'Missing pressure reading — log a check now.'
                            : 'Over ${TyreModel.inspectionOverdueDays} days since last inspection.',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: status.caution,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.xs,
              children: [
                if (onLogPressure != null)
                  TextButton.icon(
                    onPressed: onLogPressure,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Log Check'),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEdit != null)
                      TextButton.icon(
                        onPressed: onEdit,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Edit'),
                      ),
                    TextButton(
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: accent,
                      ),
                      child: const Text('Details'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _pressureColor(TyreModel t, TyreStatusColors status) {
    if (!t.hasPressureReading) return status.caution;
    final diffPct = t.targetPressurePsi > 0
        ? ((t.currentPressurePsi - t.targetPressurePsi).abs() /
                t.targetPressurePsi) *
            100
        : 0.0;
    if (diffPct >= 20) return status.critical;
    if (diffPct >= 10) return status.caution;
    return status.optimal;
  }

  Color _treadColor(TyreModel t, TyreStatusColors status) {
    if (!t.hasTreadReading) return status.caution;
    if (t.currentTreadMm <= 1.6) return status.critical;
    if (t.currentTreadMm <= 3.0) return status.caution;
    return status.optimal;
  }
}

class _SubMetricBox extends StatelessWidget {
  const _SubMetricBox({
    required this.icon,
    required this.title,
    required this.value,
    required this.subValue,
    required this.accentColor,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subValue;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 4),
              Text(title, style: context.textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall?.copyWith(
              color: accentColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            subValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
