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
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Pre-Trip Tyre Safety Inspection screen with 8-item checklist, explicit
/// unknown/unsafe condition alerts, trip readiness summary, and history.
class PreTripInspectionScreen extends ConsumerStatefulWidget {
  const PreTripInspectionScreen({super.key});

  @override
  ConsumerState<PreTripInspectionScreen> createState() =>
      _PreTripInspectionScreenState();
}

class _PreTripInspectionScreenState
    extends ConsumerState<PreTripInspectionScreen> {
  final _distanceCtrl = TextEditingController(text: '250');
  final _notesCtrl = TextEditingController();
  String _loadMode = 'normal';
  bool _submitting = false;
  bool _loadingHistory = true;
  TripCheckModel? _latestResult;
  List<TripCheckModel> _history = const [];

  final List<TripChecklistItem> _checklist = [
    const TripChecklistItem(
        key: 'pressure_checked', label: 'Check all tyre pressure readings'),
    const TripChecklistItem(
        key: 'damage_inspected', label: 'Inspect visible tyre damage'),
    const TripChecklistItem(
        key: 'tread_reviewed', label: 'Review tread depth measurements'),
    const TripChecklistItem(
        key: 'uneven_wear_checked', label: 'Check for uneven tyre wear'),
    const TripChecklistItem(
        key: 'spare_checked', label: 'Verify spare tyre condition'),
    const TripChecklistItem(
        key: 'rotation_checked', label: 'Check latest tyre rotation record'),
    const TripChecklistItem(
        key: 'reminders_reviewed', label: 'Review maintenance reminders'),
    const TripChecklistItem(
      key: 'pro_inspection_checked',
      label: 'Confirm whether any tyre requires professional inspection',
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadHistory);
  }

  @override
  void dispose() {
    _distanceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (vehicle == null) {
      if (mounted) setState(() => _loadingHistory = false);
      return;
    }
    try {
      final resp = await ref
          .read(fleetOpsRepositoryProvider)
          .fetchTripChecks(vehicle.id);
      if (mounted) {
        setState(() {
          _history = resp.data ?? const [];
          _loadingHistory = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _runCheck() async {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (vehicle == null || _submitting) return;
    final dist = double.tryParse(_distanceCtrl.text.trim());
    if (dist == null || dist < 1) {
      AppSnackBar.show(
        context,
        message: 'Enter a valid planned trip distance.',
        severity: SnackSeverity.warning,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final resp = await ref.read(fleetOpsRepositoryProvider).runTripCheck(
        vehicle.id,
        {
          'plannedDistanceKm': dist,
          'loadMode': _loadMode,
          'checklist': _checklist.map((e) => e.toJson()).toList(),
          'notes': _notesCtrl.text.trim(),
        },
      );
      if (mounted) {
        setState(() {
          _latestResult = resp.data;
          _submitting = false;
        });
        _loadHistory();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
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
    final vehicle = ref.watch(dashboardProvider).selectedVehicle;
    final completedCount = _checklist.where((c) => c.completed).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Pre-Trip Safety Check')),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'No Vehicle Selected',
                  message:
                      'Select a vehicle to run a pre-trip tyre safety check.',
                ),
              )
            : SingleChildScrollView(
                child: ResponsiveContainer(
                  maxWidth: 760,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pre-Trip Checklist ($completedCount/${_checklist.length})',
                                  style: context.textTheme.titleMedium,
                                ),
                                Text(
                                  '${((completedCount / _checklist.length) * 100).round()}%',
                                  style: context.textTheme.titleSmall?.copyWith(
                                    color: AppColors.green600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            LinearProgressIndicator(
                              value: completedCount / _checklist.length,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                              color: AppColors.green500,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            for (var i = 0; i < _checklist.length; i++)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(_checklist[i].label),
                                value: _checklist[i].completed,
                                onChanged: (v) {
                                  setState(() {
                                    _checklist[i] = TripChecklistItem(
                                      key: _checklist[i].key,
                                      label: _checklist[i].label,
                                      completed: v ?? false,
                                    );
                                  });
                                },
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: AppTextField(
                                    controller: _distanceCtrl,
                                    label: 'Trip Distance (km)',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _loadMode,
                                    decoration: const InputDecoration(
                                      labelText: 'Vehicle Load',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 'normal',
                                          child: Text('Normal')),
                                      DropdownMenuItem(
                                          value: 'heavy', child: Text('Heavy')),
                                    ],
                                    onChanged: (v) => setState(
                                        () => _loadMode = v ?? 'normal'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppTextField(
                              controller: _notesCtrl,
                              label: 'Trip Notes (optional)',
                              maxLines: 2,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Evaluate Trip Readiness',
                              icon: Icons.verified_user_outlined,
                              isLoading: _submitting,
                              onPressed: _runCheck,
                            ),
                          ],
                        ),
                      ),
                      if (_latestResult != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _TripResultCard(result: _latestResult!),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Previous Pre-Trip Inspections',
                        style: context.textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_loadingHistory)
                        const Center(child: CircularProgressIndicator())
                      else if (_history.isEmpty)
                        const AppEmptyState(
                          icon: Icons.fact_check_outlined,
                          title: 'No Trip Checks Yet',
                          message:
                              'Complete your checklist above to save a pre-trip safety record.',
                        )
                      else
                        for (final item in _history) ...[
                          AppCard(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${item.plannedDistanceKm.toStringAsFixed(0)} km (${item.loadMode}) • ${item.warnings.length} alert(s)',
                                style: context.textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                DateFormat.yMMMd()
                                    .add_jm()
                                    .format(item.checkedAt),
                                style: context.textTheme.bodySmall,
                              ),
                              trailing: StatusBadge(
                                label: item.verdict.toUpperCase(),
                                tone: item.verdict == 'unsafe'
                                    ? BadgeTone.critical
                                    : item.verdict == 'caution'
                                        ? BadgeTone.caution
                                        : BadgeTone.optimal,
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
    );
  }
}

class _TripResultCard extends StatelessWidget {
  const _TripResultCard({required this.result});
  final TripCheckModel result;

  @override
  Widget build(BuildContext context) {
    final tone = result.verdict == 'unsafe'
        ? BadgeTone.critical
        : result.verdict == 'caution'
            ? BadgeTone.caution
            : BadgeTone.optimal;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Trip Readiness Summary',
                  style: context.textTheme.titleMedium),
              StatusBadge(
                label: result.verdict.toUpperCase(),
                tone: tone,
              ),
            ],
          ),
          if (result.disclaimer.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(result.disclaimer, style: context.textTheme.bodySmall),
          ],
          if (result.warnings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final w in result.warnings) ...[
              Text(
                '• [${w.position}] ${w.message}',
                style: context.textTheme.bodyMedium,
              ),
              if (w.recommendation.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 6),
                  child: Text(w.recommendation,
                      style: context.textTheme.bodySmall),
                ),
            ],
          ],
        ],
      ),
    );
  }
}
