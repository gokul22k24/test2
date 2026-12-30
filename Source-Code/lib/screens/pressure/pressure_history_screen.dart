import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../constants/unit_formatter.dart';
import '../../models/telemetry_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_loading.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/trend_sparkline.dart';

/// Pressure History & Analytics screen with vehicle/tyre filters,
/// daily/weekly/monthly views, variation alerts, and CSV report download.
class PressureHistoryScreen extends ConsumerStatefulWidget {
  const PressureHistoryScreen({super.key});

  @override
  ConsumerState<PressureHistoryScreen> createState() =>
      _PressureHistoryScreenState();
}

class _PressureHistoryScreenState extends ConsumerState<PressureHistoryScreen> {
  String _period = 'daily';
  String? _filterTyreId;
  bool _loading = true;
  String? _error;

  PressureAnalyticsSummary? _analytics;
  List<PressureLogRecord> _logs = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (vehicle == null) {
      setState(() => _loading = false);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final repo = ref.read(pressureRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.fetchAnalytics(
          vehicle.id,
          tyreId: _filterTyreId,
          period: _period,
        ),
        repo.fetchVehiclePressureLogs(
          vehicle.id,
          tyreId: _filterTyreId,
        ),
      ]);
      if (mounted) {
        setState(() {
          _analytics = (results[0] as dynamic).data as PressureAnalyticsSummary?;
          _logs = (results[1] as dynamic).data as List<PressureLogRecord>? ??
              const [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = ErrorHandler.map(e).message;
        });
      }
    }
  }

  Future<void> _exportCsv() async {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (vehicle == null) return;
    try {
      final csv = await ref.read(pressureRepositoryProvider).downloadCsvReport(
            vehicle.id,
            tyreId: _filterTyreId,
          );
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      AppDialog.info(
        context,
        title: 'Pressure Report Ready (CSV)',
        icon: Icons.download_done_rounded,
        message:
            'CSV report copied to clipboard (${csv.split('\n').length - 1} rows).\n\n'
            'You can paste it into Excel or Google Sheets.',
      );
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
    final dashboard = ref.watch(dashboardProvider);
    final units = ref.watch(unitPreferencesProvider);
    final vehicle = dashboard.selectedVehicle;
    final tyres = dashboard.tyres;

    final chartValues =
        _analytics?.series.map((s) => s.avgPsi).toList() ?? const <double>[];
    final targetRef = _analytics?.series.isNotEmpty == true
        ? _analytics!.series.first.targetPsi
        : vehicle?.recommendedFrontPsi;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pressure History & Analytics'),
        actions: [
          if (vehicle != null && _logs.isNotEmpty)
            IconButton(
              tooltip: 'Download CSV Report',
              icon: const Icon(Icons.download_outlined),
              onPressed: _exportCsv,
            ),
        ],
      ),
      body: SafeArea(
        child: vehicle == null
            ? const AppEmptyState(
                icon: Icons.directions_car_outlined,
                title: 'No Vehicle Selected',
                message: 'Select a vehicle to view pressure history and charts.',
              )
            : RefreshIndicator(
                color: AppColors.green500,
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ResponsiveContainer(
                    maxWidth: 760,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Filters
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<String?>(
                                isExpanded: true,
                                initialValue: _filterTyreId,
                                decoration: const InputDecoration(
                                  labelText: 'Filter by tyre',
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('All Tyres'),
                                  ),
                                  for (final t in tyres)
                                    DropdownMenuItem<String?>(
                                      value: t.id,
                                      child: Text('${t.position} — ${t.brand}'),
                                    ),
                                ],
                                onChanged: (id) {
                                  setState(() => _filterTyreId = id);
                                  _load();
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(
                                    value: 'daily',
                                    label: Text('Daily'),
                                  ),
                                  ButtonSegment(
                                    value: 'weekly',
                                    label: Text('Weekly'),
                                  ),
                                  ButtonSegment(
                                    value: 'monthly',
                                    label: Text('Monthly'),
                                  ),
                                ],
                                selected: {_period},
                                onSelectionChanged: (s) {
                                  setState(() => _period = s.first);
                                  _load();
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (_loading)
                          const AppLoadingIndicator(
                            label: 'Loading pressure analytics...',
                          )
                        else if (_error != null)
                          AppErrorView(message: _error!, onRetry: _load)
                        else if (_logs.isEmpty)
                          const AppEmptyState(
                            icon: Icons.timeline_rounded,
                            title: 'No Historical Pressure Data',
                            message:
                                'Record pressure readings to unlock daily, weekly, '
                                'and monthly variation charts and leak detection.',
                          )
                        else ...[
                          if (_analytics?.repeatedPressureLoss == true) ...[
                            AppErrorBanner(
                              message:
                                  'Repeated pressure loss detected! Inspect for slow punctures or valve leaks.',
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if ((_analytics?.unusualVariations.length ?? 0) > 0) ...[
                            AppCard(
                              borderColor: context.statusColors.caution,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: context.statusColors.caution,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '${_analytics!.unusualVariations.length} unusual pressure swing(s) (≥ 5 PSI) detected.',
                                      style: context.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Pressure Variation (${_period.toUpperCase()})',
                                      style: context.textTheme.titleMedium,
                                    ),
                                    Text(
                                      'Avg ${UnitFormatter.pressure(_analytics?.averagePsi ?? 0, unit: units.pressureUnit)}',
                                      style: context.textTheme.labelMedium
                                          ?.copyWith(color: AppColors.green600),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                TrendSparkline(
                                  values: chartValues,
                                  referenceValue: targetRef,
                                  accentColor: AppColors.green500,
                                  unit: ' PSI',
                                ),
                              ],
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
                                        'Recorded Measurements (${_logs.length})',
                                        style: context.textTheme.titleMedium,
                                      ),
                                    ),
                                    AppButton(
                                      label: 'Export CSV',
                                      icon: Icons.download_outlined,
                                      variant: AppButtonVariant.outlined,
                                      height: 36,
                                      onPressed: _exportCsv,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                for (final item in _logs) ...[
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    leading: Icon(
                                      item.isManual
                                          ? Icons.edit_note_rounded
                                          : Icons.bluetooth_connected_rounded,
                                      color: item.status == 'critical'
                                          ? context.statusColors.critical
                                          : item.status == 'caution'
                                              ? context.statusColors.caution
                                              : context.statusColors.optimal,
                                    ),
                                    title: Text(
                                      '${UnitFormatter.pressure(item.pressurePsi, unit: units.pressureUnit)} '
                                      '(${item.isManual ? 'Manual' : 'TPMS Sensor'})',
                                      style: context.textTheme.titleSmall,
                                    ),
                                    subtitle: Text(
                                      '${DateFormat('d MMM y, HH:mm').format(item.recordedAt)} • '
                                      'Target ${UnitFormatter.pressure(item.targetPsiSnapshot, unit: units.pressureUnit, decimals: 0)}',
                                      style: context.textTheme.bodySmall,
                                    ),
                                    trailing: StatusBadge(
                                      label: item.status.toUpperCase(),
                                      tone: item.status == 'critical'
                                          ? BadgeTone.critical
                                          : item.status == 'caution'
                                              ? BadgeTone.caution
                                              : BadgeTone.optimal,
                                      compact: true,
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
