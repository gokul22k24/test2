import 'package:material_ui/material_ui.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_card.dart';

/// Interactive bar chart comparing current vs recommended pressure for FL/FR/RL/RR.
class PressureComparisonChart extends StatefulWidget {
  const PressureComparisonChart({
    super.key,
    required this.tyres,
    required this.pressureUnit,
    this.onTyreSelected,
  });

  final List<TyreModel> tyres;
  final String pressureUnit;
  final ValueChanged<TyreModel>? onTyreSelected;

  @override
  State<PressureComparisonChart> createState() =>
      _PressureComparisonChartState();
}

class _PressureComparisonChartState extends State<PressureComparisonChart> {
  String? _selectedPosition;

  static const _positions = ['FL', 'FR', 'RL', 'RR'];

  TyreModel? _find(String pos) {
    for (final t in widget.tyres) {
      if (t.position.toUpperCase() == pos) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final items = _positions.map(_find).toList();
    final maxPsi = items.fold<double>(40, (acc, t) {
      if (t == null) return acc;
      final candidate = [t.currentPressurePsi, t.targetPressurePsi]
          .reduce((a, b) => a > b ? a : b);
      return candidate > acc ? candidate : acc;
    });
    final scaleMax = (maxPsi * 1.15).clamp(36.0, 120.0);

    final selectedTyre =
        _selectedPosition != null ? _find(_selectedPosition!) : null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pressure Monitoring',
                      style: context.textTheme.titleMedium,
                    ),
                    Text(
                      'Tap a wheel bar to inspect reading vs recommended target',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _LegendDot(color: AppColors.green500, label: 'Current'),
              const SizedBox(width: AppSpacing.sm),
              _LegendDot(
                color: context.statusColors.cardBorder,
                label: 'Target',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 174,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _positions.length; i++)
                  Expanded(
                    child: _PressureBarGroup(
                      position: _positions[i],
                      tyre: items[i],
                      scaleMax: scaleMax,
                      isSelected: _selectedPosition == _positions[i],
                      barColor: switch (items[i]?.healthStatus) {
                        TyreHealthStatus.critical => status.critical,
                        TyreHealthStatus.caution => status.caution,
                        TyreHealthStatus.inspectionRequired => status.info,
                        TyreHealthStatus.optimal => status.optimal,
                        null => context.statusColors.cardBorder,
                      },
                      targetColor: context.statusColors.cardBorder,
                      onTap: () {
                        setState(() {
                          _selectedPosition = _positions[i];
                        });
                        final t = items[i];
                        if (t != null) widget.onTyreSelected?.call(t);
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (selectedTyre != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: context.colorScheme.surfaceContainerLow,
                borderRadius: AppRadius.button,
              ),
              child: Row(
                children: [
                  Text(
                    selectedTyre.position,
                    style: context.textTheme.labelLarge,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Current ${UnitFormatter.pressure(selectedTyre.currentPressurePsi, unit: widget.pressureUnit)} '
                      '• Target ${UnitFormatter.pressure(selectedTyre.targetPressurePsi, unit: widget.pressureUnit, decimals: 0)}',
                      style: context.textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PressureBarGroup extends StatelessWidget {
  const _PressureBarGroup({
    required this.position,
    required this.tyre,
    required this.scaleMax,
    required this.isSelected,
    required this.barColor,
    required this.targetColor,
    required this.onTap,
  });

  final String position;
  final TyreModel? tyre;
  final double scaleMax;
  final bool isSelected;
  final Color barColor;
  final Color targetColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final currentRatio =
        ((tyre?.currentPressurePsi ?? 0) / scaleMax).clamp(0.0, 1.0);
    final targetRatio =
        ((tyre?.targetPressurePsi ?? 0) / scaleMax).clamp(0.0, 1.0);
    const maxBarHeight = 104.0;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.button,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              tyre != null && tyre!.currentPressurePsi > 0
                  ? tyre!.currentPressurePsi.toStringAsFixed(0)
                  : '--',
              style: context.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? context.colorScheme.onSurface
                    : context.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: maxBarHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: currentRatio * maxBarHeight),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (_, h, _) => Container(
                      width: 14,
                      height: h.clamp(4.0, maxBarHeight),
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: targetRatio * maxBarHeight),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (_, h, _) => Container(
                      width: 10,
                      height: h.clamp(4.0, maxBarHeight),
                      decoration: BoxDecoration(
                        color: targetColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              position,
              style: context.textTheme.labelMedium?.copyWith(
                color: isSelected
                    ? AppColors.green500
                    : context.colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: context.textTheme.labelSmall),
      ],
    );
  }
}
