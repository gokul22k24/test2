import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/fleet_ops_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Smart Tyre Rotation Reminder screen with interactive current-to-suggested
/// position map, configurable drivetrain/intervals, and rotation history.
class RotationScreen extends ConsumerStatefulWidget {
  const RotationScreen({super.key});

  @override
  ConsumerState<RotationScreen> createState() => _RotationScreenState();
}

class _RotationScreenState extends ConsumerState<RotationScreen> {
  RotationScheduleModel? _schedule;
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
          .fetchRotationSchedule(vehicle.id);
      if (mounted) {
        setState(() {
          _schedule = resp.data;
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

  Future<void> _showConfigSheet(RotationScheduleModel s) async {
    final kmCtrl =
        TextEditingController(text: s.intervalKm.toStringAsFixed(0));
    final daysCtrl = TextEditingController(text: s.intervalDays.toString());
    var drivetrain = s.drivetrainType;
    var pattern = s.preferredRotationPattern;
    var directional = s.directionalTyres;
    var staggered = s.staggeredFitment;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Rotation Settings'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: kmCtrl,
                  label: 'Rotation Interval (km)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: daysCtrl,
                  label: 'Rotation Interval (days)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: drivetrain,
                  decoration: const InputDecoration(labelText: 'Drivetrain'),
                  items: const [
                    DropdownMenuItem(value: 'fwd', child: Text('FWD')),
                    DropdownMenuItem(value: 'rwd', child: Text('RWD')),
                    DropdownMenuItem(value: 'awd', child: Text('AWD')),
                    DropdownMenuItem(value: '4wd', child: Text('4WD')),
                  ],
                  onChanged: (v) => setLocal(() => drivetrain = v ?? 'fwd'),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: pattern,
                  decoration:
                      const InputDecoration(labelText: 'Rotation Pattern'),
                  items: const [
                    DropdownMenuItem(
                        value: 'auto', child: Text('Auto (Recommended)')),
                    DropdownMenuItem(
                        value: 'forward_cross', child: Text('Forward Cross')),
                    DropdownMenuItem(
                        value: 'rearward_cross', child: Text('Rearward Cross')),
                    DropdownMenuItem(
                        value: 'x_pattern', child: Text('X-Pattern')),
                    DropdownMenuItem(
                        value: 'front_to_rear', child: Text('Front-to-Rear')),
                    DropdownMenuItem(
                        value: 'side_to_side', child: Text('Side-to-Side')),
                    DropdownMenuItem(
                        value: 'five_tyre_cross',
                        child: Text('5-Tyre Cross')),
                  ],
                  onChanged: (v) => setLocal(() => pattern = v ?? 'auto'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Directional tyres'),
                  value: directional,
                  onChanged: (v) => setLocal(() => directional = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Staggered front/rear sizes'),
                  value: staggered,
                  onChanged: (v) => setLocal(() => staggered = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        final resp =
            await ref.read(fleetOpsRepositoryProvider).updateRotationConfig(
          s.vehicleId,
          {
            'rotationIntervalKm': double.tryParse(kmCtrl.text) ?? 10000,
            'rotationIntervalDays': int.tryParse(daysCtrl.text) ?? 180,
            'drivetrainType': drivetrain,
            'preferredRotationPattern': pattern,
            'directionalTyres': directional,
            'staggeredFitment': staggered,
          },
        );
        if (mounted) {
          setState(() => _schedule = resp.data);
          AppSnackBar.show(
            context,
            message: 'Rotation schedule updated.',
            severity: SnackSeverity.success,
          );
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
  }

  Future<void> _recordRotation(RotationScheduleModel s) async {
    final odoCtrl = TextEditingController(
      text: s.currentOdometerKm.toStringAsFixed(0),
    );
    final centerCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Tyre Rotation'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pattern: ${s.recommendation.label}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: odoCtrl,
                label: 'Odometer Reading (km)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: centerCtrl,
                label: 'Service Center (optional)',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: costCtrl,
                label: 'Service Cost',
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply Rotation'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        final resp =
            await ref.read(fleetOpsRepositoryProvider).recordRotation(
          s.vehicleId,
          {
            'odometerKm': double.tryParse(odoCtrl.text) ?? s.currentOdometerKm,
            'rotationPattern': s.recommendation.pattern,
            'positionMap': s.recommendation.suggestedPositionMap,
            'serviceCenter': centerCtrl.text.trim(),
            'cost': double.tryParse(costCtrl.text) ?? 0,
          },
        );
        if (mounted) {
          setState(() => _schedule = resp.data);
          await ref.read(dashboardProvider.notifier).selectVehicle(s.vehicleId);
          if (!mounted) return;
          AppSnackBar.show(
            context,
            message: 'Tyre positions rotated and reminder reset.',
            severity: SnackSeverity.success,
          );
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
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = ref.watch(dashboardProvider).selectedVehicle;
    final statusColors = context.statusColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tyre Rotation Reminder'),
        actions: [
          if (_schedule != null)
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: 'Configure Pattern & Interval',
              onPressed: () => _showConfigSheet(_schedule!),
            ),
        ],
      ),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'No Vehicle Selected',
                  message: 'Add or select a vehicle to manage tyre rotation.',
                ),
              )
            : _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? AppErrorView(
                        message: _error!,
                        onRetry: _load,
                      )
                    : _schedule == null
                        ? const SizedBox.shrink()
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ResponsiveContainer(
                                maxWidth: 760,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    AppCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Rotation Status',
                                                style: context
                                                    .textTheme.titleMedium,
                                              ),
                                              StatusBadge(
                                                label: _schedule!.status ==
                                                        'overdue'
                                                    ? 'Overdue'
                                                    : _schedule!.status ==
                                                            'due_soon'
                                                        ? 'Due Soon'
                                                        : 'On Track',
                                                tone: _schedule!.status ==
                                                        'overdue'
                                                    ? BadgeTone.critical
                                                    : _schedule!.status ==
                                                            'due_soon'
                                                        ? BadgeTone.caution
                                                        : BadgeTone.optimal,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          LinearProgressIndicator(
                                            value: (_schedule!
                                                        .kmDrivenSinceRotation /
                                                    _schedule!.intervalKm)
                                                .clamp(0.0, 1.0),
                                            minHeight: 8,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            color: _schedule!.status ==
                                                    'overdue'
                                                ? statusColors.critical
                                                : AppColors.green500,
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          Wrap(
                                            spacing: AppSpacing.lg,
                                            runSpacing: AppSpacing.sm,
                                            children: [
                                              _MetricChip(
                                                label: 'Driven Since Rotation',
                                                value:
                                                    '${_schedule!.kmDrivenSinceRotation.toStringAsFixed(0)} km',
                                              ),
                                              _MetricChip(
                                                label: 'Next Due Odometer',
                                                value:
                                                    '${_schedule!.nextDueKm.toStringAsFixed(0)} km',
                                              ),
                                              _MetricChip(
                                                label: 'Next Due Date',
                                                value: _schedule!.nextDueDate !=
                                                        null
                                                    ? DateFormat.yMMMd().format(
                                                        _schedule!.nextDueDate!)
                                                    : 'Not set',
                                              ),
                                              _MetricChip(
                                                label: 'Last Rotation',
                                                value: _schedule!
                                                            .lastRotationDate !=
                                                        null
                                                    ? DateFormat.yMMMd().format(
                                                        _schedule!
                                                            .lastRotationDate!)
                                                    : 'Never',
                                              ),
                                            ],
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
                                            'Suggested Rotation Diagram',
                                            style:
                                                context.textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _schedule!.recommendation.label,
                                            style: context.textTheme.titleSmall
                                                ?.copyWith(
                                                    color: AppColors.green600),
                                          ),
                                          if (_schedule!.recommendation.reason
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              _schedule!.recommendation.reason,
                                              style:
                                                  context.textTheme.bodySmall,
                                            ),
                                          ],
                                          const SizedBox(height: AppSpacing.md),
                                          Wrap(
                                            spacing: AppSpacing.sm,
                                            runSpacing: AppSpacing.sm,
                                            children: _schedule!.recommendation
                                                .suggestedPositionMap.entries
                                                .map(
                                                  (e) => Chip(
                                                    avatar: const Icon(
                                                      Icons
                                                          .swap_horiz_rounded,
                                                      size: 18,
                                                    ),
                                                    label: Text(
                                                      '${e.key} → ${e.value}',
                                                      style: context
                                                          .textTheme.labelLarge,
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                          const SizedBox(height: AppSpacing.lg),
                                          AppButton(
                                            label: 'Mark Rotation Completed',
                                            icon: Icons.sync_rounded,
                                            onPressed: () =>
                                                _recordRotation(_schedule!),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xl),
                                    Text(
                                      'Rotation History',
                                      style: context.textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    if (_schedule!.history.isEmpty)
                                      const AppEmptyState(
                                        icon: Icons.history_rounded,
                                        title: 'No Rotations Recorded',
                                        message:
                                            'Complete your first rotation above to track position history.',
                                      )
                                    else
                                      for (final h in _schedule!.history) ...[
                                        AppCard(
                                          child: ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: const Icon(
                                              Icons.sync_rounded,
                                              color: AppColors.green600,
                                            ),
                                            title: Text(
                                              '${h.rotationPattern.replaceAll('_', ' ').toUpperCase()} • ${h.odometerKm.toStringAsFixed(0)} km',
                                              style:
                                                  context.textTheme.titleSmall,
                                            ),
                                            subtitle: Text(
                                              '${DateFormat.yMMMd().format(h.performedAt)}${h.serviceCenter.isNotEmpty ? ' • ${h.serviceCenter}' : ''}',
                                              style:
                                                  context.textTheme.bodySmall,
                                            ),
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

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.bodySmall),
        Text(value, style: context.textTheme.titleSmall),
      ],
    );
  }
}
