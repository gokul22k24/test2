import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/unit_formatter.dart';
import '../../models/fleet_ops_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../services/error_handler.dart';
import '../../services/responsive.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/dashboard/trend_sparkline.dart';

/// Advanced Analytics Dashboard displaying real MongoDB metrics, interactive
/// line/bar charts, individual tyre comparisons, and period/vehicle filters.
class AnalyticsDashboardScreen extends ConsumerStatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  ConsumerState<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState
    extends ConsumerState<AnalyticsDashboardScreen> {
  String _period = 'monthly';
  VehicleAnalyticsModel? _analytics;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (vehicle == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await ref
          .read(fleetOpsRepositoryProvider)
          .fetchVehicleAnalytics(vehicle.id, period: _period);
      if (mounted) {
        setState(() {
          _analytics = resp.data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorHandler.map(e).message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dash = ref.watch(dashboardProvider);
    final vehicle = dash.selectedVehicle;
    final units = ref.watch(unitPreferencesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Advanced Analytics')),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.analytics_outlined,
                  title: 'No Vehicle Selected',
                  message: 'Select a vehicle to view tyre analytics.',
                ),
              )
            : _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : _analytics == null
                        ? const SizedBox.shrink()
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ResponsiveContainer(
                                maxWidth: 820,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Vehicle & Period filter row
                                    Wrap(
                                      spacing: AppSpacing.md,
                                      runSpacing: AppSpacing.sm,
                                      alignment:
                                          WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (dash.vehicles.isNotEmpty)
                                          DropdownButton<String>(
                                            value: vehicle.id,
                                            items: dash.vehicles
                                                .map((v) => DropdownMenuItem(
                                                      value: v.id,
                                                      child: Text(v.name),
                                                    ))
                                                .toList(),
                                            onChanged: (id) async {
                                              if (id != null) {
                                                await ref
                                                    .read(dashboardProvider
                                                        .notifier)
                                                    .selectVehicle(id);
                                                _load();
                                              }
                                            },
                                          ),
                                        SegmentedButton<String>(
                                          segments: const [
                                            ButtonSegment(
                                                value: 'daily',
                                                label: Text('Day')),
                                            ButtonSegment(
                                                value: 'weekly',
                                                label: Text('Week')),
                                            ButtonSegment(
                                                value: 'monthly',
                                                label: Text('Month')),
                                            ButtonSegment(
                                                value: 'yearly',
                                                label: Text('Year')),
                                          ],
                                          selected: {_period},
                                          onSelectionChanged: (s) {
                                            setState(() => _period = s.first);
                                            _load();
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    ResponsiveGrid(
                                      columns:
                                          Responsive.isCompact(context) ? 2 : 4,
                                      children: [
                                        _KpiCard(
                                          label: 'Overall Health',
                                          value: '${_analytics!.healthScore}%',
                                        ),
                                        _KpiCard(
                                          label: 'Avg Pressure',
                                          value: _analytics!.averagePressurePsi >
                                                  0
                                              ? UnitFormatter.pressure(
                                                  _analytics!
                                                      .averagePressurePsi,
                                                  unit: units.pressureUnit,
                                                )
                                              : '--',
                                        ),
                                        _KpiCard(
                                          label: 'Avg Tread',
                                          value:
                                              '${_analytics!.averageTreadMm.toStringAsFixed(1)} mm',
                                        ),
                                        _KpiCard(
                                          label: 'Distance Travelled',
                                          value: UnitFormatter.distance(
                                            _analytics!
                                                .totalDistanceTravelledKm,
                                            unit: units.distanceUnit,
                                          ),
                                        ),
                                        _KpiCard(
                                          label: 'Maintenance Spend',
                                          value:
                                              '₹${_analytics!.totalMaintenanceSpend.toStringAsFixed(0)}',
                                        ),
                                        _KpiCard(
                                          label: 'Rotations Done',
                                          value:
                                              '${_analytics!.completedRotationsCount}',
                                        ),
                                        _KpiCard(
                                          label: 'Upcoming Tasks',
                                          value:
                                              '${_analytics!.upcomingMaintenanceCount}',
                                        ),
                                        _KpiCard(
                                          label: 'Active Tyres',
                                          value:
                                              '${_analytics!.activeTyreCount}',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    AppCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Historical Pressure Variations',
                                            style:
                                                context.textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          _analytics!.pressureTrend.length >= 2
                                              ? SizedBox(
                                                  height: 64,
                                                  child: TrendSparkline(
                                                    values: _analytics!
                                                        .pressureTrend,
                                                    accentColor: AppColors.green500,
                                                  ),
                                                )
                                              : Text(
                                                  'Log at least 2 pressure periods to plot trend.',
                                                  style: context
                                                      .textTheme.bodySmall,
                                                ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    AppCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Tread Depth Trend (mm)',
                                            style:
                                                context.textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          _analytics!.treadTrend.length >= 2
                                              ? SizedBox(
                                                  height: 64,
                                                  child: TrendSparkline(
                                                    values:
                                                        _analytics!.treadTrend,
                                                    accentColor: AppColors.infoLight,
                                                  ),
                                                )
                                              : Text(
                                                  'Log at least 2 tread inspection periods to plot trend.',
                                                  style: context
                                                      .textTheme.bodySmall,
                                                ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    AppCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Maintenance Expenses by Category',
                                            style:
                                                context.textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          if (_analytics!
                                              .expenseByCategory.isEmpty)
                                            Text(
                                              'No maintenance expenses recorded yet.',
                                              style:
                                                  context.textTheme.bodySmall,
                                            )
                                          else
                                            _ExpenseBarChart(
                                              items: _analytics!
                                                  .expenseByCategory,
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    Text(
                                      'Individual Tyre Comparison',
                                      style: context.textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    for (final t
                                        in _analytics!.tyreComparisons) ...[
                                      AppCard(
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${t.position} • ${t.brand}',
                                                  style: context
                                                      .textTheme.titleSmall,
                                                ),
                                                Text(
                                                  'Tread ${t.currentTreadMm.toStringAsFixed(1)} mm • Wear ${t.wearPercentage.toStringAsFixed(0)}%',
                                                  style: context
                                                      .textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '${t.healthScore}%',
                                              style: context
                                                  .textTheme.titleMedium
                                                  ?.copyWith(
                                                      color:
                                                          AppColors.green600),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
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

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: context.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _ExpenseBarChart extends StatelessWidget {
  const _ExpenseBarChart({required this.items});
  final List<ExpenseCategoryMetric> items;

  @override
  Widget build(BuildContext context) {
    final maxCost = items.fold<double>(
      1,
      (prev, e) => e.totalCost > prev ? e.totalCost : prev,
    );
    return Column(
      children: items.map((e) {
        final ratio = (e.totalCost / maxCost).clamp(0.05, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    e.category.replaceAll('_', ' ').toUpperCase(),
                    style: context.textTheme.labelMedium,
                  ),
                  Text(
                    '₹${e.totalCost.toStringAsFixed(0)}',
                    style: context.textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: AppColors.green500,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
