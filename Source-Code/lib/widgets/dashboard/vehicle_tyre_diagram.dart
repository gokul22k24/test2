import 'package:material_ui/material_ui.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_button.dart';
import '../common/app_card.dart';
import '../common/status_badge.dart';

/// Interactive top-view vehicle illustration displaying FL, FR, RL, RR, and
/// SPARE tyre health, pressure, and tread depth directly on the diagram.
class VehicleTyreDiagramCard extends StatefulWidget {
  const VehicleTyreDiagramCard({
    super.key,
    required this.tyres,
    required this.pressureUnit,
    this.onTyreOpen,
    this.onAddTyre,
    this.onRotatePressed,
  });

  final List<TyreModel> tyres;
  final String pressureUnit;
  final ValueChanged<TyreModel>? onTyreOpen;
  final ValueChanged<String>? onAddTyre;
  final VoidCallback? onRotatePressed;

  @override
  State<VehicleTyreDiagramCard> createState() => _VehicleTyreDiagramCardState();
}

class _VehicleTyreDiagramCardState extends State<VehicleTyreDiagramCard>
    with SingleTickerProviderStateMixin {
  String _selectedPosition = 'FL';

  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduceMotion && _hasAttentionTyre) {
      _pulseController.forward(from: 0);
    }
  }

  bool get _hasAttentionTyre => widget.tyres.any(
        (t) => t.healthStatus != TyreHealthStatus.optimal,
      );

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  TyreModel? _tyreAt(String position) {
    for (final t in widget.tyres) {
      if (t.position.toUpperCase() == position.toUpperCase()) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final selectedTyre = _tyreAt(_selectedPosition);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interactive Vehicle Map',
                      style: context.textTheme.titleMedium,
                    ),
                    Text(
                      'Tap any tyre (or spare) to inspect health & position history',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (widget.onRotatePressed != null)
                AppButton(
                  label: 'Rotate',
                  icon: Icons.sync_rounded,
                  variant: AppButtonVariant.outlined,
                  height: 36,
                  onPressed: widget.onRotatePressed,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Centered responsive top-view vehicle diagram
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: 1.05,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final h = constraints.maxHeight;

                        return Stack(
                          children: [
                            // Top-view vehicle chassis painter
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _TopViewCarPainter(
                                  isDark: context.theme.brightness ==
                                      Brightness.dark,
                                ),
                              ),
                            ),

                            // Front Left (FL)
                            Positioned(
                              left: 0,
                              top: h * 0.14,
                              width: w * 0.34,
                              child: _WheelCallout(
                                position: 'FL',
                                alignRight: false,
                                tyre: _tyreAt('FL'),
                                pressureUnit: widget.pressureUnit,
                                isSelected: _selectedPosition == 'FL',
                                pulse: _pulseController.value,
                                statusColors: status,
                                onTap: () => _handleTap('FL'),
                              ),
                            ),

                            // Front Right (FR)
                            Positioned(
                              right: 0,
                              top: h * 0.14,
                              width: w * 0.34,
                              child: _WheelCallout(
                                position: 'FR',
                                alignRight: true,
                                tyre: _tyreAt('FR'),
                                pressureUnit: widget.pressureUnit,
                                isSelected: _selectedPosition == 'FR',
                                pulse: _pulseController.value,
                                statusColors: status,
                                onTap: () => _handleTap('FR'),
                              ),
                            ),

                            // Rear Left (RL)
                            Positioned(
                              left: 0,
                              top: h * 0.56,
                              width: w * 0.34,
                              child: _WheelCallout(
                                position: 'RL',
                                alignRight: false,
                                tyre: _tyreAt('RL'),
                                pressureUnit: widget.pressureUnit,
                                isSelected: _selectedPosition == 'RL',
                                pulse: _pulseController.value,
                                statusColors: status,
                                onTap: () => _handleTap('RL'),
                              ),
                            ),

                            // Rear Right (RR)
                            Positioned(
                              right: 0,
                              top: h * 0.56,
                              width: w * 0.34,
                              child: _WheelCallout(
                                position: 'RR',
                                alignRight: true,
                                tyre: _tyreAt('RR'),
                                pressureUnit: widget.pressureUnit,
                                isSelected: _selectedPosition == 'RR',
                                pulse: _pulseController.value,
                                statusColors: status,
                                onTap: () => _handleTap('RR'),
                              ),
                            ),

                            // Trunk Spare Tyre node
                            Positioned(
                              left: w * 0.33,
                              right: w * 0.33,
                              bottom: h * 0.03,
                              child: _SpareTyreChip(
                                tyre: _tyreAt('SPARE'),
                                isSelected: _selectedPosition == 'SPARE',
                                statusColors: status,
                                onTap: () => _handleTap('SPARE'),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Selected wheel quick bar
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.colorScheme.surfaceContainerLow,
              borderRadius: AppRadius.button,
              border: Border.all(color: status.cardBorder),
            ),
            child: Row(
              children: [
                StatusBadge(
                  label: _selectedPosition,
                  tone: BadgeTone.info,
                  compact: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: selectedTyre != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${selectedTyre.brand} ${selectedTyre.model}'
                                  .trim(),
                              style: context.textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${selectedTyre.hasPressureReading ? UnitFormatter.pressure(selectedTyre.currentPressurePsi, unit: widget.pressureUnit) : 'No pressure'}'
                              ' • ${selectedTyre.hasTreadReading ? UnitFormatter.treadMm(selectedTyre.currentTreadMm) : 'No tread'}'
                              ' • ${selectedTyre.healthLabel}',
                              style: context.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        )
                      : Text(
                          'No tyre assigned to $_selectedPosition',
                          style: context.textTheme.bodySmall,
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (selectedTyre != null)
                  AppButton(
                    label: 'Details',
                    variant: AppButtonVariant.accent,
                    height: 34,
                    onPressed: () => widget.onTyreOpen?.call(selectedTyre),
                  )
                else
                  AppButton(
                    label: 'Add',
                    variant: AppButtonVariant.outlined,
                    height: 34,
                    onPressed: () => widget.onAddTyre?.call(_selectedPosition),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleTap(String position) {
    setState(() => _selectedPosition = position);
  }
}

class _WheelCallout extends StatelessWidget {
  const _WheelCallout({
    required this.position,
    required this.alignRight,
    required this.tyre,
    required this.pressureUnit,
    required this.isSelected,
    required this.pulse,
    required this.statusColors,
    required this.onTap,
  });

  final String position;
  final bool alignRight;
  final TyreModel? tyre;
  final String pressureUnit;
  final bool isSelected;
  final double pulse;
  final TyreStatusColors statusColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = tyre;
    final needsAttention = t != null && t.healthStatus != TyreHealthStatus.optimal;

    final accent = switch (t?.healthStatus) {
      TyreHealthStatus.optimal => statusColors.optimal,
      TyreHealthStatus.caution ||
      TyreHealthStatus.inspectionRequired =>
        statusColors.caution,
      TyreHealthStatus.critical => statusColors.critical,
      null => AppColors.slate400,
    };

    final wheelPill = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 26,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.navy950,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? AppColors.green400 : accent,
          width: isSelected ? 2.6 : 2.0,
        ),
        boxShadow: [
          if (needsAttention || isSelected)
            BoxShadow(
              color: accent.withValues(
                alpha: needsAttention ? (0.25 + pulse * 0.35) : 0.35,
              ),
              blurRadius: needsAttention ? (8 + pulse * 10) : 10,
            ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        position,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
        ),
      ),
    );

    final labelCol = Expanded(
      child: Column(
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            t != null && t.hasPressureReading
                ? UnitFormatter.pressure(
                    t.currentPressurePsi,
                    unit: pressureUnit,
                    decimals: 0,
                  )
                : (t == null ? 'Empty' : '—'),
            style: context.textTheme.labelMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            t != null && t.hasTreadReading
                ? UnitFormatter.treadMm(t.currentTreadMm)
                : (t == null ? 'Tap +' : 'Inspect'),
            style: context.textTheme.labelSmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          children: alignRight
              ? [wheelPill, const SizedBox(width: 6), labelCol]
              : [labelCol, const SizedBox(width: 6), wheelPill],
        ),
      ),
    );
  }
}

class _SpareTyreChip extends StatelessWidget {
  const _SpareTyreChip({
    required this.tyre,
    required this.isSelected,
    required this.statusColors,
    required this.onTap,
  });

  final TyreModel? tyre;
  final bool isSelected;
  final TyreStatusColors statusColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = tyre;
    final accent = switch (t?.healthStatus) {
      TyreHealthStatus.optimal => statusColors.optimal,
      TyreHealthStatus.caution ||
      TyreHealthStatus.inspectionRequired =>
        statusColors.caution,
      TyreHealthStatus.critical => statusColors.critical,
      null => AppColors.slate400,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.badge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.navy950,
          borderRadius: AppRadius.badge,
          border: Border.all(
            color: isSelected ? AppColors.green400 : accent,
            width: isSelected ? 2.2 : 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.album_outlined, size: 13, color: accent),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                t != null ? 'SPARE' : '+ SPARE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopViewCarPainter extends CustomPainter {
  _TopViewCarPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bodyW = size.width * 0.34;
    final bodyH = size.height * 0.78;
    final bodyTop = size.height * 0.08;
    final bodyRect = Rect.fromLTWH(cx - bodyW / 2, bodyTop, bodyW, bodyH);

    // Subtle ground shadow beneath car
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bodyRect.inflate(6).shift(const Offset(0, 4)),
        Radius.circular(bodyW * 0.32),
      ),
      Paint()
        ..color = AppColors.navy950.withValues(alpha: isDark ? 0.55 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Axle struts connecting left & right wheels
    final axlePaint = Paint()
      ..color = AppColors.slate400.withValues(alpha: 0.45)
      ..strokeWidth = 3.0;
    canvas.drawLine(
      Offset(cx - bodyW * 0.72, size.height * 0.23),
      Offset(cx + bodyW * 0.72, size.height * 0.23),
      axlePaint,
    );
    canvas.drawLine(
      Offset(cx - bodyW * 0.72, size.height * 0.65),
      Offset(cx + bodyW * 0.72, size.height * 0.65),
      axlePaint,
    );

    // Side mirrors
    final mirrorPaint = Paint()..color = AppColors.navy700;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - bodyW / 2 - 7, bodyTop + bodyH * 0.29),
          width: 12,
          height: 7,
        ),
        const Radius.circular(3),
      ),
      mirrorPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + bodyW / 2 + 7, bodyTop + bodyH * 0.29),
          width: 12,
          height: 7,
        ),
        const Radius.circular(3),
      ),
      mirrorPaint,
    );

    // Main car body shell
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      Radius.circular(bodyW * 0.30),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navy700, AppColors.navy900],
        ).createShader(bodyRect),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = AppColors.slate300.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Headlight accents
    final headlightPaint = Paint()
      ..color = AppColors.green400.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - bodyW * 0.34, bodyTop + 10),
      Offset(cx - bodyW * 0.14, bodyTop + 6),
      headlightPaint,
    );
    canvas.drawLine(
      Offset(cx + bodyW * 0.14, bodyTop + 6),
      Offset(cx + bodyW * 0.34, bodyTop + 10),
      headlightPaint,
    );

    // Taillight accents
    final taillightPaint = Paint()
      ..color = AppColors.dangerDark.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - bodyW * 0.32, bodyTop + bodyH - 8),
      Offset(cx - bodyW * 0.12, bodyTop + bodyH - 6),
      taillightPaint,
    );
    canvas.drawLine(
      Offset(cx + bodyW * 0.12, bodyTop + bodyH - 6),
      Offset(cx + bodyW * 0.32, bodyTop + bodyH - 8),
      taillightPaint,
    );

    // Windshield
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, bodyTop + bodyH * 0.30),
          width: bodyW * 0.76,
          height: bodyH * 0.16,
        ),
        const Radius.circular(12),
      ),
      Paint()..color = AppColors.navy950,
    );

    // Panoramic roof
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, bodyTop + bodyH * 0.50),
          width: bodyW * 0.68,
          height: bodyH * 0.22,
        ),
        const Radius.circular(10),
      ),
      Paint()..color = AppColors.navy800.withValues(alpha: 0.9),
    );

    // Rear glass
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, bodyTop + bodyH * 0.71),
          width: bodyW * 0.70,
          height: bodyH * 0.10,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.navy950,
    );
  }

  @override
  bool shouldRepaint(covariant _TopViewCarPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}
