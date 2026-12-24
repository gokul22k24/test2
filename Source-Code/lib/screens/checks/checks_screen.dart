import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/tyre_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/responsive.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/log_pressure_dialog.dart';
import '../../widgets/dashboard/rotate_tyres_dialog.dart';
import '../../widgets/dashboard/tyre_health_card.dart';
import '../../widgets/dashboard/vehicle_tyre_diagram.dart';

/// Detailed Tyre Health Monitoring screen showing live condition for every tyre
/// of the selected vehicle across Healthy, Needs Attention, Critical, and
/// Inspection Required categories.
class ChecksScreen extends ConsumerStatefulWidget {
  const ChecksScreen({super.key});

  @override
  ConsumerState<ChecksScreen> createState() => _ChecksScreenState();
}

class _ChecksScreenState extends ConsumerState<ChecksScreen> {
  bool _showRetired = false;
  List<TyreModel> _retiredTyres = const [];
  String? _retiredLoadedForVehicleId;

  Future<void> _toggleRetired(String vehicleId, bool show) async {
    setState(() => _showRetired = show);
    if (!show || _retiredLoadedForVehicleId == vehicleId) return;

    try {
      final res = await ref
          .read(tyreRepositoryProvider)
          .fetchVehicleTyres(vehicleId, includeRetired: true);
      if (mounted) {
        setState(() {
          _retiredTyres =
              (res.data ?? const []).where((t) => !t.isActive).toList();
          _retiredLoadedForVehicleId = vehicleId;
        });
      }
    } catch (_) {
      // Keep UI responsive
    }
  }

  void _openRegisterTyre(String vehicleId, {String? position}) {
    context.push(
      AppRoutes.tyreForm,
      extra: {
        'vehicleId': vehicleId,
        if (position != null) 'position': position,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(dashboardProvider);
    final units = ref.watch(unitPreferencesProvider);
    final vehicle = dashboard.selectedVehicle;
    final tyres = dashboard.tyres;

    final healthyCount =
        tyres.where((t) => t.healthStatus == TyreHealthStatus.optimal).length;
    final attentionCount =
        tyres.where((t) => t.healthStatus == TyreHealthStatus.caution).length;
    final criticalCount =
        tyres.where((t) => t.healthStatus == TyreHealthStatus.critical).length;
    final inspectCount = tyres
        .where((t) => t.healthStatus == TyreHealthStatus.inspectionRequired)
        .length;

    final spareTyres = tyres.where((t) => t.isSpare).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tyre Health'),
        actions: [
          if (vehicle != null)
            IconButton(
              tooltip: 'Register tyre',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _openRegisterTyre(vehicle.id),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.green500,
          onRefresh: () async {
            _retiredLoadedForVehicleId = null;
            await ref.read(dashboardProvider.notifier).load(isRefresh: true);
            if (_showRetired && vehicle != null) {
              await _toggleRetired(vehicle.id, true);
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (vehicle == null)
                    AppEmptyState(
                      icon: Icons.directions_car_outlined,
                      title: 'Select A Vehicle First',
                      message:
                          'Register a vehicle in the Vehicles tab to monitor '
                          'all four primary tyres and optional spare tyres.',
                      actionLabel: 'Go to Vehicles',
                      onAction: () => context.go(AppRoutes.vehicles),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${vehicle.name} Tyres',
                                style: context.textTheme.titleLarge,
                              ),
                              Text(
                                '${tyres.length} active • pull down to refresh live readings',
                                style: context.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        AppButton(
                          label: 'Add Tyre',
                          icon: Icons.add_rounded,
                          variant: AppButtonVariant.accent,
                          height: 40,
                          onPressed: () => _openRegisterTyre(vehicle.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Category summary strip
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        StatusBadge(
                          label: '$healthyCount Healthy',
                          tone: BadgeTone.optimal,
                          icon: Icons.check_circle_rounded,
                        ),
                        StatusBadge(
                          label: '$attentionCount Needs Attention',
                          tone: BadgeTone.caution,
                          icon: Icons.warning_amber_rounded,
                        ),
                        StatusBadge(
                          label: '$criticalCount Critical',
                          tone: BadgeTone.critical,
                          icon: Icons.dangerous_rounded,
                        ),
                        if (inspectCount > 0)
                          StatusBadge(
                            label: '$inspectCount Inspection Required',
                            tone: BadgeTone.info,
                            icon: Icons.schedule_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Interactive top-view vehicle diagram
                    VehicleTyreDiagramCard(
                      tyres: tyres,
                      pressureUnit: units.pressureUnit,
                      onTyreOpen: (tyre) =>
                          context.push(AppRoutes.tyreDetailPath(tyre.id)),
                      onAddTyre: (pos) =>
                          _openRegisterTyre(vehicle.id, position: pos),
                      onRotatePressed: () => showRotateTyresDialog(
                        context,
                        ref,
                        vehicleId: vehicle.id,
                        currentOdometerKm: vehicle.odometerKm,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 4 Primary Tyre Health Cards
                    ResponsiveGrid(
                      columns: Responsive.isExpanded(context) ? 2 : 1,
                      children: [
                        for (final spec in const [
                          ('FL', 'Front Left'),
                          ('FR', 'Front Right'),
                          ('RL', 'Rear Left'),
                          ('RR', 'Rear Right'),
                        ])
                          TyreHealthCard(
                            position: spec.$1,
                            positionLabel: spec.$2,
                            pressureUnit: units.pressureUnit,
                            tyre: dashboard.tyreAt(spec.$1),
                            onTap: () {
                              final t = dashboard.tyreAt(spec.$1);
                              if (t != null) {
                                context.push(AppRoutes.tyreDetailPath(t.id));
                              } else {
                                _openRegisterTyre(
                                  vehicle.id,
                                  position: spec.$1,
                                );
                              }
                            },
                            onLogPressure: dashboard.tyreAt(spec.$1) == null
                                ? null
                                : () => showLogPressureDialog(
                                      context,
                                      ref,
                                      tyre: dashboard.tyreAt(spec.$1)!,
                                    ),
                            onEdit: dashboard.tyreAt(spec.$1) == null
                                ? null
                                : () => context.push(
                                      AppRoutes.tyreForm,
                                      extra: {
                                        'vehicleId': vehicle.id,
                                        'tyre': dashboard.tyreAt(spec.$1),
                                      },
                                    ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Spare Tyres section
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Spare Tyres',
                            style: context.textTheme.titleMedium,
                          ),
                        ),
                        if (spareTyres.length < 2)
                          TextButton.icon(
                            onPressed: () => _openRegisterTyre(
                              vehicle.id,
                              position:
                                  spareTyres.isEmpty ? 'SPARE' : 'SPARE_2',
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Spare Tyre'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (spareTyres.isEmpty)
                      AppCard(
                        child: Text(
                          'No spare tyre registered yet. Tap "Add Spare Tyre" to monitor it.',
                          style: context.textTheme.bodySmall,
                        ),
                      )
                    else
                      ResponsiveGrid(
                        columns: Responsive.isExpanded(context) ? 2 : 1,
                        children: [
                          for (final spare in spareTyres)
                            TyreHealthCard(
                              position: spare.position,
                              positionLabel: spare.position == 'SPARE_2'
                                  ? 'Spare Tyre #2'
                                  : 'Spare Tyre',
                              pressureUnit: units.pressureUnit,
                              tyre: spare,
                              onTap: () => context.push(
                                AppRoutes.tyreDetailPath(spare.id),
                              ),
                              onLogPressure: () => showLogPressureDialog(
                                context,
                                ref,
                                tyre: spare,
                              ),
                              onEdit: () => context.push(
                                AppRoutes.tyreForm,
                                extra: {
                                  'vehicleId': vehicle.id,
                                  'tyre': spare,
                                },
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.lg),

                    // Historical Retired / Replaced Tyres
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Show Retired / Replaced Tyres',
                              style: context.textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              'Historical records stay accessible after replacement.',
                              style: context.textTheme.bodySmall,
                            ),
                            value: _showRetired,
                            onChanged: (val) =>
                                _toggleRetired(vehicle.id, val),
                          ),
                          if (_showRetired) ...[
                            const Divider(),
                            if (_retiredTyres.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'No retired tyres recorded for ${vehicle.name}.',
                                  style: context.textTheme.bodySmall,
                                ),
                              )
                            else
                              for (final rt in _retiredTyres)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: const Icon(
                                    Icons.history_rounded,
                                    color: AppColors.slate400,
                                  ),
                                  title: Text(
                                    '${rt.brand} ${rt.model}'.trim(),
                                    style: context.textTheme.titleSmall,
                                  ),
                                  subtitle: Text(
                                    '${rt.sizeSpec} • ${rt.retiredReason ?? 'Replaced'}',
                                    style: context.textTheme.bodySmall,
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () => context.push(
                                    AppRoutes.tyreDetailPath(rt.id),
                                  ),
                                ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  Text(
                    'Health Monitoring Tools',
                    style: context.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveGrid(
                    children: [
                      _HealthModuleCard(
                        icon: Icons.speed_rounded,
                        title: 'Pressure Monitoring',
                        description:
                            'Log PSI, bar, or kPa readings manually and compare against manufacturer targets.',
                        onTap: () => context.push(AppRoutes.pressureMonitor),
                      ),
                      _HealthModuleCard(
                        icon: Icons.show_chart_rounded,
                        title: 'Pressure History & Analytics',
                        description:
                            'Track daily, weekly, and monthly trends, pressure loss alerts, and export CSV.',
                        onTap: () => context.push(AppRoutes.pressureHistory),
                      ),
                      _HealthModuleCard(
                        icon: Icons.straighten_rounded,
                        title: 'Tread Depth Monitoring',
                        description:
                            'Record manual mm gauge readings, detect uneven wear, and monitor safety limits.',
                        onTap: () => context.push(AppRoutes.treadMonitor),
                      ),
                      _HealthModuleCard(
                        icon: Icons.document_scanner_outlined,
                        title: 'AI Tread & Damage Scan',
                        description:
                            'Capture tyre photos for AI-assisted tread pattern and damage screening.',
                        onTap: () => context.push(AppRoutes.aiInspection),
                      ),
                      _HealthModuleCard(
                        icon: Icons.sync_rounded,
                        title: 'Tyre Rotation Reminder',
                        description:
                            'View drivetrain-specific rotation diagrams, intervals, and history.',
                        onTap: () => context.push(AppRoutes.rotation),
                      ),
                      _HealthModuleCard(
                        icon: Icons.build_circle_outlined,
                        title: 'Alignment & Balancing',
                        description:
                            'Track alignment inspections, wheel balancing, and steering symptoms.',
                        onTap: () => context.push(AppRoutes.alignment),
                      ),
                      _HealthModuleCard(
                        icon: Icons.tire_repair_outlined,
                        title: 'Replacement Estimation',
                        description:
                            'Estimate remaining tyre life with confidence indicators and safety alerts.',
                        onTap: () => context.push(AppRoutes.replacement),
                      ),
                      _HealthModuleCard(
                        icon: Icons.analytics_outlined,
                        title: 'Advanced Analytics',
                        description:
                            'Inspect trends, maintenance spend charts, and per-tyre comparisons.',
                        onTap: () => context.push(AppRoutes.analytics),
                      ),
                      _HealthModuleCard(
                        icon: Icons.verified_user_outlined,
                        title: 'Pre-Trip Safety Check',
                        description:
                            'Run an 8-point pre-trip safety checklist before long journeys.',
                        onTap: () => context.push(AppRoutes.tripCheck),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthModuleCard extends StatelessWidget {
  const _HealthModuleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.navy700 : AppColors.green50,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              icon,
              color: isDark ? AppColors.green400 : AppColors.green600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: context.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(description, style: context.textTheme.bodySmall),
        ],
      ),
    );
  }
}
