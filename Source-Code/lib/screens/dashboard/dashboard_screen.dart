import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/unit_formatter.dart';
import '../../models/dashboard_models.dart';
import '../../models/tyre_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/responsive.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_loading.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/common/tyretrack_logo.dart';
import '../../widgets/dashboard/health_score_gauge.dart';
import '../../widgets/dashboard/pressure_comparison_chart.dart';
import '../../widgets/dashboard/rotate_tyres_dialog.dart';
import '../../widgets/dashboard/tyre_position_card.dart';
import '../../widgets/dashboard/vehicle_tyre_diagram.dart';

/// Information-rich TyreTrack Home Dashboard backed by live `/api/v1` APIs.
/// Zero hardcoded sample vehicle/tyre values are displayed.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).isAuthenticated) {
        ref.read(dashboardProvider.notifier).load();
      }
    });
  }

  Future<void> _refresh() {
    return ref.read(dashboardProvider.notifier).load(isRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final dashboard = ref.watch(dashboardProvider);
    final units = ref.watch(unitPreferencesProvider);
    final isDark = context.theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const TyreTrackBrandMark(logoSize: 30, fontSize: 18),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.alerts),
            icon: Badge(
              isLabelVisible: dashboard.unreadAlertsCount > 0,
              label: Text('${dashboard.unreadAlertsCount}'),
              backgroundColor: AppColors.dangerLight,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(context.theme.brightness),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.green500,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header: Greeting, User Name, Profile Avatar & Notification link
                  _DashboardHeader(
                    user: auth.user,
                    unreadCount: dashboard.unreadAlertsCount,
                    onProfileTap: () => context.push(AppRoutes.settings),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (!auth.isAuthenticated)
                    _GuestSignInCard(
                      onSignIn: () => context.push(AppRoutes.login),
                    )
                  else if (dashboard.isLoading)
                    const _DashboardSkeleton()
                  else if (dashboard.error != null)
                    AppErrorView.fromException(
                      dashboard.error!,
                      onRetry: () => ref.read(dashboardProvider.notifier).load(),
                    )
                  else if (dashboard.selectedVehicle == null)
                    AppEmptyState(
                      icon: Icons.directions_car_outlined,
                      title: 'No Vehicles Added Yet',
                      message:
                          'Add your first vehicle and register its tyres to view '
                          'live pressure, tread depth, health scores, and reminders.',
                      actionLabel: 'Open Check Screen',
                      onAction: () => context.go(AppRoutes.checks),
                    )
                  else ...[
                    // 2. Vehicle Information & Switcher
                    _VehicleInfoCard(
                      vehicle: dashboard.selectedVehicle!,
                      vehicles: dashboard.vehicles,
                      distanceUnit: units.distanceUnit,
                      onSelectVehicle: (id) =>
                          ref.read(dashboardProvider.notifier).selectVehicle(id),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 3. Overall Tyre Health Circular Indicator
                    _OverallHealthHero(
                      score: dashboard.overallHealthScore,
                      averageTreadMm: dashboard.averageTreadMm,
                      activeTyreCount: dashboard.tyres.length,
                      remainingKm:
                          dashboard.analytics?.minEstimatedRemainingKm ?? 0,
                      distanceUnit: units.distanceUnit,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 9. Quick Actions
                    Text(
                      'Quick Actions',
                      style: context.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveGrid(
                      columns: Responsive.isCompact(context) ? 2 : 4,
                      children: [
                        _QuickActionTile(
                          icon: Icons.speed_rounded,
                          label: 'Add Pressure',
                          onTap: () => context.push(AppRoutes.pressureMonitor),
                        ),
                        _QuickActionTile(
                          icon: Icons.document_scanner_outlined,
                          label: 'Scan Tyre',
                          onTap: () => context.push(AppRoutes.aiInspection),
                        ),
                        _QuickActionTile(
                          icon: Icons.build_outlined,
                          label: 'Add Service',
                          onTap: () => context.go(AppRoutes.maintenance),
                        ),
                        _QuickActionTile(
                          icon: Icons.verified_user_outlined,
                          label: 'Pre-Trip Check',
                          onTap: () => context.push(AppRoutes.tripCheck),
                        ),
                        _QuickActionTile(
                          icon: Icons.analytics_outlined,
                          label: 'Analytics',
                          onTap: () => context.push(AppRoutes.analytics),
                        ),
                        _QuickActionTile(
                          icon: Icons.sync_rounded,
                          label: 'Rotation',
                          onTap: () => context.push(AppRoutes.rotation),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 4. Interactive Top-View Vehicle Map + Tyre Cards
                    VehicleTyreDiagramCard(
                      tyres: dashboard.tyres,
                      pressureUnit: units.pressureUnit,
                      onTyreOpen: (tyre) =>
                          context.push(AppRoutes.tyreDetailPath(tyre.id)),
                      onAddTyre: (pos) => context.push(
                        AppRoutes.tyreForm,
                        extra: {
                          'vehicleId': dashboard.selectedVehicle!.id,
                          'position': pos,
                        },
                      ),
                      onRotatePressed: () => showRotateTyresDialog(
                        context,
                        ref,
                        vehicleId: dashboard.selectedVehicle!.id,
                        currentOdometerKm:
                            dashboard.selectedVehicle!.odometerKm,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    Text(
                      'Tyre Overview',
                      style: context.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveGrid(
                      columns: Responsive.isExpanded(context) ? 4 : 2,
                      children: [
                        for (final spec in const [
                          ('FL', 'Front Left'),
                          ('FR', 'Front Right'),
                          ('RL', 'Rear Left'),
                          ('RR', 'Rear Right'),
                        ])
                          TyrePositionCard(
                            position: spec.$1,
                            positionLabel: spec.$2,
                            pressureUnit: units.pressureUnit,
                            tyre: dashboard.tyreAt(spec.$1),
                            onTap: () {
                              final t = dashboard.tyreAt(spec.$1);
                              context.push(
                                AppRoutes.tyreDetailPath(t?.id ?? spec.$1),
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 5. Pressure Monitoring Chart
                    PressureComparisonChart(
                      tyres: dashboard.tyres,
                      pressureUnit: units.pressureUnit,
                      onTyreSelected: (tyre) =>
                          context.push(AppRoutes.tyreDetailPath(tyre.id)),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 6. Tread Monitoring Summary
                    _TreadMonitoringCard(
                      tyres: dashboard.tyres,
                      averageTreadMm: dashboard.averageTreadMm,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 7. Maintenance Reminders
                    _RemindersSection(
                      reminders: dashboard.reminders,
                      distanceUnit: units.distanceUnit,
                      onViewAll: () => context.go(AppRoutes.maintenance),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 8. Recent Activities
                    _RecentActivitiesSection(
                      activities: dashboard.recentActivities,
                    ),
                    const SizedBox(height: AppSpacing.lg),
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.user,
    required this.unreadCount,
    required this.onProfileTap,
  });

  final UserModel? user;
  final int unreadCount;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final greeting = UnitFormatter.greetingForHour(DateTime.now().hour);
    final displayName =
        (user?.name.isNotEmpty ?? false) ? user!.name : 'Driver';
    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting,',
                style: context.textTheme.bodyMedium,
              ),
              Text(
                displayName,
                style: context.textTheme.headlineMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (unreadCount > 0) ...[
          StatusBadge(
            label: '$unreadCount alerts',
            tone: BadgeTone.critical,
            compact: true,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        InkWell(
          onTap: onProfileTap,
          borderRadius: AppRadius.badge,
          child: CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.navy900,
            child: Text(
              initials.isEmpty ? 'T' : initials,
              style: const TextStyle(
                color: AppColors.green400,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GuestSignInCard extends StatelessWidget {
  const _GuestSignInCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return AppHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge(
            label: 'SIGN IN REQUIRED',
            tone: BadgeTone.info,
            compact: true,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Connect your vehicle data',
            style: context.textTheme.headlineSmall?.copyWith(
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sign in to load live tyre pressure, tread depth, AI scans, and '
            'service reminders from the TyreTrack backend.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.slate300,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Sign In',
            icon: Icons.login_rounded,
            variant: AppButtonVariant.accent,
            onPressed: onSignIn,
          ),
        ],
      ),
    );
  }
}

class _VehicleInfoCard extends StatelessWidget {
  const _VehicleInfoCard({
    required this.vehicle,
    required this.vehicles,
    required this.distanceUnit,
    required this.onSelectVehicle,
  });

  final VehicleModel vehicle;
  final List<VehicleModel> vehicles;
  final String distanceUnit;
  final ValueChanged<String> onSelectVehicle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.theme.brightness == Brightness.dark
                  ? AppColors.navy700
                  : AppColors.slate100,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.directions_car_filled_rounded,
              color: AppColors.green500,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.name,
                  style: context.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${vehicle.make} ${vehicle.model} (${vehicle.year})'
                  '${vehicle.plate.isNotEmpty ? ' • ${vehicle.plate}' : ''}',
                  style: context.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Mileage: ${UnitFormatter.distance(vehicle.odometerKm, unit: distanceUnit)}',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: AppColors.green600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (vehicles.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Switch vehicle',
              icon: const Icon(Icons.swap_horiz_rounded),
              onSelected: onSelectVehicle,
              itemBuilder: (_) => [
                for (final v in vehicles)
                  PopupMenuItem(
                    value: v.id,
                    child: Row(
                      children: [
                        if (v.isPrimary)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppColors.green500,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            '${v.name}${v.plate.isNotEmpty ? ' (${v.plate})' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${v.healthScore}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _OverallHealthHero extends StatelessWidget {
  const _OverallHealthHero({
    required this.score,
    required this.averageTreadMm,
    required this.activeTyreCount,
    required this.remainingKm,
    required this.distanceUnit,
  });

  final int score;
  final double averageTreadMm;
  final int activeTyreCount;
  final int remainingKm;
  final String distanceUnit;

  @override
  Widget build(BuildContext context) {
    return AppHeroCard(
      child: Row(
        children: [
          HealthScoreGauge(score: score, size: 112),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: 'OVERALL TYRE HEALTH',
                  tone: BadgeTone.optimal,
                  compact: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  score >= 75
                      ? 'Your tyres are road-ready.'
                      : score >= 45
                          ? 'Schedule a checkup soon.'
                          : 'Immediate attention needed.',
                  style: context.textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _HeroStat(
                      label: 'Avg Tread',
                      value: averageTreadMm > 0
                          ? UnitFormatter.treadMm(averageTreadMm)
                          : '--',
                    ),
                    _HeroStat(
                      label: 'Tyres',
                      value: '$activeTyreCount',
                    ),
                    if (remainingKm > 0)
                      _HeroStat(
                        label: 'Est. Life',
                        value: UnitFormatter.distance(
                          remainingKm,
                          unit: distanceUnit,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.slate300),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.white,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.navy700 : AppColors.green50,
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
            child: Icon(
              icon,
              size: 18,
              color: isDark ? AppColors.green400 : AppColors.green600,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: context.textTheme.labelMedium?.copyWith(
                color: context.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _TreadMonitoringCard extends StatelessWidget {
  const _TreadMonitoringCard({
    required this.tyres,
    required this.averageTreadMm,
  });

  final List<TyreModel> tyres;
  final double averageTreadMm;

  @override
  Widget build(BuildContext context) {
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
                    Text('Tread Monitoring', style: context.textTheme.titleMedium),
                    Text(
                      'Average tread depth and wear condition across active wheels',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                averageTreadMm > 0 ? UnitFormatter.treadMm(averageTreadMm) : '--',
                style: context.textTheme.titleLarge?.copyWith(
                  color: AppColors.green600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (tyres.isEmpty)
            Text(
              'No tread readings logged yet.',
              style: context.textTheme.bodySmall,
            )
          else
            for (final tyre in tyres) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        tyre.position,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: context.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: AppRadius.badge,
                        child: LinearProgressIndicator(
                          value: (tyre.treadLifePercent / 100).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: context.colorScheme.surfaceContainer,
                          color: tyre.currentTreadMm <= 1.6
                              ? context.statusColors.critical
                              : tyre.currentTreadMm <= 3.0
                                  ? context.statusColors.caution
                                  : context.statusColors.optimal,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${UnitFormatter.treadMm(tyre.currentTreadMm)} • '
                      '${UnitFormatter.treadConditionLabel(tyre.currentTreadMm)}',
                      style: context.textTheme.labelSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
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

class _RemindersSection extends StatelessWidget {
  const _RemindersSection({
    required this.reminders,
    required this.distanceUnit,
    required this.onViewAll,
  });

  final List<ReminderItem> reminders;
  final String distanceUnit;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Maintenance Reminders',
                  style: context.textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                child: const Text('View all'),
              ),
            ],
          ),
          if (reminders.isEmpty)
            Text(
              'No upcoming rotation, alignment, or inspection reminders.',
              style: context.textTheme.bodySmall,
            )
          else
            for (final r in reminders.take(4)) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(
                  Icons.event_repeat_rounded,
                  color: AppColors.green500,
                ),
                title: Text(r.title, style: context.textTheme.titleSmall),
                subtitle: Text(
                  [
                    if (r.dueDate != null)
                      'Due ${UnitFormatter.shortDate(r.dueDate!)}',
                    if (r.dueOdometerKm != null)
                      'at ${UnitFormatter.distance(r.dueOdometerKm!, unit: distanceUnit)}',
                  ].join(' '),
                  style: context.textTheme.bodySmall,
                ),
                trailing: StatusBadge(
                  label: r.status.toUpperCase(),
                  tone: r.status == 'overdue'
                      ? BadgeTone.critical
                      : r.status == 'due'
                          ? BadgeTone.caution
                          : BadgeTone.info,
                  compact: true,
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _RecentActivitiesSection extends StatelessWidget {
  const _RecentActivitiesSection({required this.activities});

  final List<DashboardActivity> activities;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Activities', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (activities.isEmpty)
            Text(
              'Pressure checks, AI inspections, and service logs will appear here.',
              style: context.textTheme.bodySmall,
            )
          else
            for (final item in activities)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  switch (item.kind) {
                    ActivityKind.pressure => Icons.speed_rounded,
                    ActivityKind.inspection => Icons.document_scanner_outlined,
                    ActivityKind.maintenance => Icons.build_outlined,
                    ActivityKind.alert => Icons.warning_amber_rounded,
                  },
                  size: 20,
                  color: item.kind == ActivityKind.alert
                      ? context.statusColors.caution
                      : AppColors.green500,
                ),
                title: Text(item.title, style: context.textTheme.titleSmall),
                subtitle: Text(
                  item.subtitle,
                  style: context.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  UnitFormatter.relativeTime(item.timestamp),
                  style: context.textTheme.labelSmall,
                ),
              ),
        ],
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        AppSkeletonBox(height: 88, borderRadius: AppRadius.lg),
        SizedBox(height: AppSpacing.lg),
        AppSkeletonBox(height: 152, borderRadius: AppRadius.lg),
        SizedBox(height: AppSpacing.lg),
        AppSkeletonBox(height: 120, borderRadius: AppRadius.lg),
      ],
    );
  }
}
