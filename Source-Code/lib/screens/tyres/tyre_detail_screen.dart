import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../models/tyre_trend_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_loading.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/log_pressure_dialog.dart';
import '../../widgets/dashboard/trend_sparkline.dart';

/// Displays complete specifications, historical pressure & tread condition trends,
/// quick pressure logging, edit, retire, and position history for a single tyre.
class TyreDetailScreen extends ConsumerStatefulWidget {
  const TyreDetailScreen({super.key, required this.tyreId});

  final String tyreId;

  @override
  ConsumerState<TyreDetailScreen> createState() => _TyreDetailScreenState();
}

class _TyreDetailScreenState extends ConsumerState<TyreDetailScreen> {
  TyreModel? _tyre;
  List<PressureLogEntry> _pressureHistory = const [];
  List<TreadInspectionEntry> _inspectionHistory = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    for (final t in ref.read(dashboardProvider).tyres) {
      if (t.id == widget.tyreId || t.position == widget.tyreId) {
        _tyre = t;
        break;
      }
    }

    final repo = ref.read(tyreRepositoryProvider);
    try {
      final detailRes = await repo.fetchTyreDetail(widget.tyreId);
      final targetTyre = detailRes.data ?? _tyre;

      List<PressureLogEntry> pressure = const [];
      List<TreadInspectionEntry> inspections = const [];
      if (targetTyre != null) {
        final results = await Future.wait([
          _safe(() => repo.fetchPressureHistory(targetTyre.id), null),
          _safe(() => repo.fetchInspectionHistory(targetTyre.id), null),
        ]);
        pressure = (results[0] as dynamic)?.data as List<PressureLogEntry>? ??
            const [];
        inspections =
            (results[1] as dynamic)?.data as List<TreadInspectionEntry>? ??
                const [];
      }

      if (mounted) {
        setState(() {
          _tyre = targetTyre;
          _pressureHistory = pressure;
          _inspectionHistory = inspections;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          if (_tyre == null) _error = ErrorHandler.map(e).message;
        });
      }
    }
  }

  Future<T?> _safe<T>(Future<T> Function() fn, T fallback) async {
    try {
      return await fn();
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _retireTyre(TyreModel tyre) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Retire ${tyre.brand} (${tyre.position})?',
      message:
          'This marks the tyre as replaced/retired and frees position '
          '${tyre.position} for a new tyre. All historical trends remain intact.',
      confirmLabel: 'Retire Tyre',
      isDestructive: true,
      icon: Icons.history_rounded,
    );
    if (!confirmed || !mounted) return;

    try {
      final odo = ref.read(dashboardProvider).selectedVehicle?.odometerKm;
      await ref.read(tyreRepositoryProvider).retireTyre(
            tyreId: tyre.id,
            reason: 'Replaced by user',
            finalOdometerKm: odo,
          );
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Tyre retired and archived with full history.',
          severity: SnackSeverity.success,
        );
        await _load();
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(e).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(unitPreferencesProvider);
    final t = _tyre;

    // Reverse API descending logs to chronological oldest -> newest for sparklines
    final pressurePoints = _pressureHistory.reversed
        .map((e) => e.pressurePsi)
        .toList();
    final treadPoints = _inspectionHistory.reversed
        .map((e) => e.effectiveTreadMm)
        .whereType<double>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(t != null ? 'Tyre — ${t.position}' : 'Tyre Detail'),
        actions: [
          if (t != null)
            IconButton(
              tooltip: 'Edit tyre',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await context.push<bool>(
                  AppRoutes.tyreForm,
                  extra: {'vehicleId': t.vehicleId, 'tyre': t},
                );
                if (updated == true) _load();
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _loading && t == null
            ? const AppLoadingIndicator(label: 'Loading tyre profile...')
            : _error != null && t == null
                ? AppErrorView(message: _error!, onRetry: _load)
                : t == null
                    ? const AppErrorView(
                        title: 'Tyre Not Found',
                        message: 'Select or register a tyre for this position.',
                      )
                    : RefreshIndicator(
                        color: AppColors.green500,
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: ResponsiveContainer(
                            maxWidth: 720,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppHeroCard(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${t.brand} ${t.model}'.trim(),
                                              style: context
                                                  .textTheme.headlineSmall
                                                  ?.copyWith(
                                                color: AppColors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${t.sizeSpec} • ${TyreModel.formatCategory(t.category)}',
                                              style: const TextStyle(
                                                color: AppColors.slate300,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(
                                        label: t.isActive
                                            ? t.healthLabel
                                            : 'RETIRED',
                                        tone: !t.isActive
                                            ? BadgeTone.info
                                            : switch (t.healthStatus) {
                                                TyreHealthStatus.optimal =>
                                                  BadgeTone.optimal,
                                                TyreHealthStatus.critical =>
                                                  BadgeTone.critical,
                                                _ => BadgeTone.caution,
                                              },
                                      ),
                                    ],
                                  ),
                                ),
                                if (t.isActive) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  AppButton(
                                    label: 'Log New Pressure Reading',
                                    icon: Icons.speed_rounded,
                                    variant: AppButtonVariant.accent,
                                    fullWidth: true,
                                    onPressed: () async {
                                      final ok = await showLogPressureDialog(
                                        context,
                                        ref,
                                        tyre: t,
                                      );
                                      if (ok) await _load();
                                    },
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.lg),

                                // Pressure Trend Chart
                                AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pressure Trend',
                                        style: context.textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Target: ${UnitFormatter.pressure(t.targetPressurePsi, unit: units.pressureUnit, decimals: 0)}',
                                        style: context.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      TrendSparkline(
                                        values: pressurePoints,
                                        referenceValue: t.targetPressurePsi,
                                        accentColor: AppColors.green500,
                                        unit: ' PSI',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Tread Depth Trend Chart
                                AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tread Depth Trend',
                                        style: context.textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Legal minimum: 1.6 mm • Wear: ${t.hasTreadReading ? '${t.wearPercent.toStringAsFixed(0)}%' : 'Not measured'}',
                                        style: context.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      TrendSparkline(
                                        values: treadPoints,
                                        referenceValue: 1.6,
                                        accentColor: AppColors.infoLight,
                                        unit: ' mm',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Specifications',
                                        style: context.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      _SpecRow(
                                        'Current Pressure',
                                        t.hasPressureReading
                                            ? UnitFormatter.pressure(
                                                t.currentPressurePsi,
                                                unit: units.pressureUnit,
                                              )
                                            : 'Not recorded',
                                      ),
                                      _SpecRow(
                                        'Current / Initial Tread',
                                        t.hasTreadReading
                                            ? '${UnitFormatter.treadMm(t.currentTreadMm)} / '
                                                '${UnitFormatter.treadMm(t.initialTreadMm)}'
                                            : 'Not measured',
                                      ),
                                      _SpecRow(
                                        'Last Inspection',
                                        t.lastCheckedAt != null
                                            ? DateFormat('d MMM y')
                                                .format(t.lastCheckedAt!)
                                            : 'Never',
                                      ),
                                      _SpecRow(
                                        'Serial Number',
                                        t.serialNumber.isEmpty
                                            ? '—'
                                            : t.serialNumber,
                                      ),
                                      _SpecRow(
                                        'DOT Code',
                                        (t.dotCode?.isNotEmpty ?? false)
                                            ? t.dotCode!
                                            : '—',
                                      ),
                                      _SpecRow(
                                        'Expected Lifespan',
                                        t.expectedLifespanKm != null
                                            ? UnitFormatter.distance(
                                                t.expectedLifespanKm!,
                                                unit: units.distanceUnit,
                                              )
                                            : '—',
                                      ),
                                      _SpecRow(
                                        'Installed Date',
                                        t.installedAt != null
                                            ? DateFormat('d MMM y')
                                                .format(t.installedAt!)
                                            : '—',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Installation & Position History',
                                        style: context.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      if (t.positionHistory.isEmpty)
                                        Text(
                                          'No position changes recorded yet.',
                                          style: context.textTheme.bodySmall,
                                        )
                                      else
                                        for (final entry
                                            in t.positionHistory.reversed)
                                          ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            dense: true,
                                            leading: const Icon(
                                              Icons.history_rounded,
                                              color: AppColors.green500,
                                            ),
                                            title: Text(
                                              '${entry.fromPosition ?? 'NEW'} → ${entry.toPosition ?? 'RETIRED'}',
                                              style:
                                                  context.textTheme.titleSmall,
                                            ),
                                            subtitle: Text(
                                              '${entry.reason.toUpperCase()} • '
                                              '${UnitFormatter.distance(entry.odometerKm, unit: units.distanceUnit)}',
                                              style:
                                                  context.textTheme.bodySmall,
                                            ),
                                            trailing: Text(
                                              DateFormat('d MMM y')
                                                  .format(entry.changedAt),
                                              style:
                                                  context.textTheme.labelSmall,
                                            ),
                                          ),
                                    ],
                                  ),
                                ),
                                if (t.isActive) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  AppButton(
                                    label: 'Retire / Replace Tyre',
                                    icon: Icons.swap_calls_rounded,
                                    variant: AppButtonVariant.danger,
                                    fullWidth: true,
                                    onPressed: () => _retireTyre(t),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(label, style: context.textTheme.bodySmall),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: context.textTheme.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
