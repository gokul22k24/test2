import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/unit_formatter.dart';
import '../../models/vehicle_model.dart';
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
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Multi-vehicle garage displaying live health %, tyres needing attention,
/// primary vehicle selection, edit, delete, and dashboard switching.
class VehiclesScreen extends ConsumerWidget {
  const VehiclesScreen({super.key});

  Future<void> _setPrimary(
    BuildContext context,
    WidgetRef ref,
    VehicleModel vehicle,
  ) async {
    try {
      await ref.read(dashboardProvider.notifier).setPrimaryVehicle(vehicle.id);
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: '${vehicle.name} is now your primary vehicle.',
          severity: SnackSeverity.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(error).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  Future<void> _deleteVehicle(
    BuildContext context,
    WidgetRef ref,
    VehicleModel vehicle,
  ) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Delete ${vehicle.name}?',
      message:
          'This will archive ${vehicle.name} (${vehicle.plate}) and pause '
          'its active reminders. Historical tyre records are preserved safely.',
      confirmLabel: 'Delete',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(vehicleRepositoryProvider).deleteVehicle(vehicle.id);
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: '${vehicle.name} deleted.',
          severity: SnackSeverity.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(error).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final units = ref.watch(unitPreferencesProvider);
    final vehicles = dashboard.vehicles;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          vehicles.isEmpty ? 'Vehicles' : 'Vehicles (${vehicles.length})',
        ),
        actions: [
          IconButton(
            tooltip: 'Register vehicle',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => context.push(AppRoutes.vehicleForm),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.green500,
          onRefresh: () =>
              ref.read(dashboardProvider.notifier).load(isRefresh: true),
          child: vehicles.isEmpty
              ? ListView(
                  children: [
                    ResponsiveContainer(
                      child: AppEmptyState(
                        icon: Icons.directions_car_outlined,
                        title: 'No Vehicles Registered',
                        message:
                            'Add your car, SUV, or fleet vehicle to start '
                            'tracking tyre pressures, tread wear, and service dates.',
                        actionLabel: 'Register Vehicle',
                        onAction: () => context.push(AppRoutes.vehicleForm),
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                  children: [
                    ResponsiveContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final v in vehicles) ...[
                            _VehicleGarageCard(
                              vehicle: v,
                              isSelected:
                                  v.id == dashboard.selectedVehicle?.id,
                              distanceUnit: units.distanceUnit,
                              pressureUnit: units.pressureUnit,
                              onSelect: () async {
                                await ref
                                    .read(dashboardProvider.notifier)
                                    .selectVehicle(v.id);
                                if (context.mounted) {
                                  context.go(AppRoutes.dashboard);
                                }
                              },
                              onSetPrimary: () => _setPrimary(context, ref, v),
                              onEdit: () => context.push(
                                AppRoutes.vehicleForm,
                                extra: v,
                              ),
                              onDelete: () => _deleteVehicle(context, ref, v),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'Register Another Vehicle',
                            icon: Icons.add_rounded,
                            variant: AppButtonVariant.outlined,
                            fullWidth: true,
                            onPressed: () =>
                                context.push(AppRoutes.vehicleForm),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _VehicleGarageCard extends StatelessWidget {
  const _VehicleGarageCard({
    required this.vehicle,
    required this.isSelected,
    required this.distanceUnit,
    required this.pressureUnit,
    required this.onSelect,
    required this.onSetPrimary,
    required this.onEdit,
    required this.onDelete,
  });

  final VehicleModel vehicle;
  final bool isSelected;
  final String distanceUnit;
  final String pressureUnit;
  final VoidCallback onSelect;
  final VoidCallback onSetPrimary;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final healthTone = vehicle.healthScore >= 75
        ? BadgeTone.optimal
        : vehicle.healthScore >= 45
            ? BadgeTone.caution
            : BadgeTone.critical;
    final healthColor = switch (healthTone) {
      BadgeTone.optimal => status.optimal,
      BadgeTone.caution => status.caution,
      _ => status.critical,
    };

    return AppCard(
      onTap: onSelect,
      borderColor: isSelected ? AppColors.green500 : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  width: 58,
                  height: 58,
                  color: context.theme.brightness == Brightness.dark
                      ? AppColors.navy700
                      : AppColors.green50,
                  child: vehicle.imageUrl.isNotEmpty
                      ? Image.network(
                          vehicle.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.directions_car_filled_rounded,
                            color: AppColors.green500,
                          ),
                        )
                      : const Icon(
                          Icons.directions_car_filled_rounded,
                          color: AppColors.green500,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            vehicle.name,
                            style: context.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (vehicle.isPrimary) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: AppColors.green500,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${vehicle.make} ${vehicle.model} • ${vehicle.year}'
                      '${vehicle.plate.isNotEmpty ? ' • ${vehicle.plate}' : ''}',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: '${vehicle.healthScore}%',
                tone: healthTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Tyre health progress bar per vehicle
          ClipRRect(
            borderRadius: AppRadius.badge,
            child: LinearProgressIndicator(
              value: (vehicle.healthScore / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: context.colorScheme.surfaceContainer,
              color: healthColor,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (vehicle.isPrimary)
                const StatusBadge(
                  label: 'PRIMARY',
                  tone: BadgeTone.optimal,
                  icon: Icons.star_rounded,
                  compact: true,
                ),
              if (isSelected)
                const StatusBadge(
                  label: 'VIEWING',
                  tone: BadgeTone.info,
                  compact: true,
                ),
              StatusBadge(
                label: vehicle.tyresNeedingAttention > 0
                    ? '${vehicle.tyresNeedingAttention} tyre${vehicle.tyresNeedingAttention == 1 ? '' : 's'} need${vehicle.tyresNeedingAttention == 1 ? 's' : ''} attention'
                    : 'All tyres healthy',
                tone: vehicle.tyresNeedingAttention > 0
                    ? BadgeTone.caution
                    : BadgeTone.optimal,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Odometer: ${UnitFormatter.distance(vehicle.odometerKm, unit: distanceUnit)}',
                style: context.textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Front: ${UnitFormatter.pressure(vehicle.recommendedFrontPsi, unit: pressureUnit, decimals: 0)}',
                style: context.textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Rear: ${UnitFormatter.pressure(vehicle.recommendedRearPsi, unit: pressureUnit, decimals: 0)}',
                style: context.textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const Divider(height: AppSpacing.xl),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              if (!vehicle.isPrimary)
                TextButton.icon(
                  onPressed: onSetPrimary,
                  icon: const Icon(Icons.star_outline_rounded, size: 17),
                  label: const Text('Set Primary'),
                )
              else
                const SizedBox.shrink(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  TextButton.icon(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: context.statusColors.critical,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
