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

/// Wheel Alignment & Balancing Management screen tracking service records,
/// expenses, and driver-reported symptoms (never claims camera alignment).
class AlignmentScreen extends ConsumerStatefulWidget {
  const AlignmentScreen({super.key});

  @override
  ConsumerState<AlignmentScreen> createState() => _AlignmentScreenState();
}

class _AlignmentScreenState extends ConsumerState<AlignmentScreen> {
  AlignmentOverviewModel? _overview;
  bool _loading = true;
  String? _error;

  static const _symptomOptions = [
    'Pulling left',
    'Pulling right',
    'Steering vibration',
    'Off-center steering wheel',
    'Uneven tread wear',
  ];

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
          .fetchAlignmentOverview(vehicle.id);
      if (mounted) {
        setState(() {
          _overview = resp.data;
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

  Future<void> _logService(AlignmentOverviewModel o) async {
    var serviceType = 'alignment';
    final odoCtrl =
        TextEditingController(text: o.currentOdometerKm.toStringAsFixed(0));
    final centerCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();
    final selectedSymptoms = <String>{};
    var unevenWear = false;
    var balancingDone = false;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Record Alignment / Balancing'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: serviceType,
                  decoration: const InputDecoration(labelText: 'Service Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'alignment', child: Text('Wheel Alignment')),
                    DropdownMenuItem(
                        value: 'balancing', child: Text('Wheel Balancing')),
                  ],
                  onChanged: (v) =>
                      setLocal(() => serviceType = v ?? 'alignment'),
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
                  label: 'Service Center',
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: costCtrl,
                  label: 'Service Expense',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Reported Symptoms',
                    style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _symptomOptions.map((sym) {
                    final active = selectedSymptoms.contains(sym);
                    return FilterChip(
                      label: Text(sym),
                      selected: active,
                      onSelected: (v) => setLocal(() {
                        if (v) {
                          selectedSymptoms.add(sym);
                        } else {
                          selectedSymptoms.remove(sym);
                        }
                      }),
                    );
                  }).toList(),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Uneven wear observed'),
                  value: unevenWear,
                  onChanged: (v) => setLocal(() => unevenWear = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Wheel balancing also performed'),
                  value: balancingDone,
                  onChanged: (v) => setLocal(() => balancingDone = v ?? false),
                ),
                AppTextField(
                  controller: notesCtrl,
                  label: 'Notes (optional)',
                  maxLines: 2,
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
              child: const Text('Save Record'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true && mounted) {
      try {
        final resp =
            await ref.read(fleetOpsRepositoryProvider).recordAlignmentService(
          o.vehicleId,
          {
            'type': serviceType,
            'odometerKm': double.tryParse(odoCtrl.text) ?? o.currentOdometerKm,
            'serviceCenter': centerCtrl.text.trim(),
            'cost': double.tryParse(costCtrl.text) ?? 0,
            'symptoms': selectedSymptoms.toList(),
            'unevenWearObserved': unevenWear,
            'balancingDone': balancingDone || serviceType == 'balancing',
            'notes': notesCtrl.text.trim(),
          },
        );
        if (mounted) {
          setState(() => _overview = resp.data);
          AppSnackBar.show(
            context,
            message: 'Service saved and next reminder scheduled.',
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
      appBar: AppBar(title: const Text('Alignment & Balancing')),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'No Vehicle Selected',
                  message:
                      'Select a vehicle to track wheel alignment and balancing.',
                ),
              )
            : _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : _overview == null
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
                                      backgroundColor:
                                          statusColors.infoContainer,
                                      borderColor: statusColors.info,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(Icons.info_outline_rounded,
                                              color: statusColors.info),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              _overview!.disclaimer,
                                              style:
                                                  context.textTheme.bodySmall,
                                            ),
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
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Alignment Status',
                                                style: context
                                                    .textTheme.titleMedium,
                                              ),
                                              StatusBadge(
                                                label: _overview!.status ==
                                                        'overdue'
                                                    ? 'Overdue'
                                                    : _overview!.status ==
                                                            'due_soon'
                                                        ? 'Due Soon'
                                                        : 'On Track',
                                                tone: _overview!.status ==
                                                        'overdue'
                                                    ? BadgeTone.critical
                                                    : _overview!.status ==
                                                            'due_soon'
                                                        ? BadgeTone.caution
                                                        : BadgeTone.optimal,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          Text(
                                            'Last Alignment: ${_overview!.lastAlignmentDate != null ? DateFormat.yMMMd().format(_overview!.lastAlignmentDate!) : 'Not recorded'} (${_overview!.lastAlignmentKm.toStringAsFixed(0)} km)',
                                            style: context.textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Next Recommended: ${_overview!.nextDueKm.toStringAsFixed(0)} km • ${_overview!.nextDueDate != null ? DateFormat.yMMMd().format(_overview!.nextDueDate!) : ''}',
                                            style: context.textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: AppSpacing.lg),
                                          AppButton(
                                            label:
                                                'Log Alignment / Balancing',
                                            icon: Icons.build_circle_outlined,
                                            onPressed: () =>
                                                _logService(_overview!),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xl),
                                    Text(
                                      'Service History',
                                      style: context.textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    if (_overview!.history.isEmpty)
                                      const AppEmptyState(
                                        icon: Icons.handyman_outlined,
                                        title: 'No Alignment History',
                                        message:
                                            'Record alignment checks, balancing, and steering symptoms here.',
                                      )
                                    else
                                      for (final h in _overview!.history) ...[
                                        AppCard(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    '${h.type.toUpperCase()} • ${h.odometerKm.toStringAsFixed(0)} km',
                                                    style: context
                                                        .textTheme.titleSmall,
                                                  ),
                                                  Text(
                                                    '₹${h.cost.toStringAsFixed(0)}',
                                                    style: context
                                                        .textTheme.titleSmall
                                                        ?.copyWith(
                                                            color: AppColors
                                                                .green600),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${DateFormat.yMMMd().format(h.performedAt)}${h.serviceCenter.isNotEmpty ? ' • ${h.serviceCenter}' : ''}',
                                                style:
                                                    context.textTheme.bodySmall,
                                              ),
                                              if (h.symptoms.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 6,
                                                  children: h.symptoms
                                                      .map(
                                                        (s) => Chip(
                                                          label: Text(s),
                                                          visualDensity:
                                                              VisualDensity
                                                                  .compact,
                                                        ),
                                                      )
                                                      .toList(),
                                                ),
                                              ],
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
