import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/unit_formatter.dart';
import '../../models/tyre_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../routing/app_routes.dart';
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

/// Complete Tyre Pressure Monitoring screen supporting PSI, bar, and kPa,
/// live comparison against manufacturer targets, and clear distinction between
/// Manual Entry and future Bluetooth TPMS sensor readings.
class PressureMonitorScreen extends ConsumerStatefulWidget {
  const PressureMonitorScreen({super.key, this.initialTyreId});

  final String? initialTyreId;

  @override
  ConsumerState<PressureMonitorScreen> createState() =>
      _PressureMonitorScreenState();
}

class _PressureMonitorScreenState extends ConsumerState<PressureMonitorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pressureCtrl = TextEditingController();
  late final _odoCtrl = TextEditingController(
    text: (ref.read(dashboardProvider).selectedVehicle?.odometerKm ?? 0)
        .toString(),
  );
  final _noteCtrl = TextEditingController();

  String? _selectedTyreId;
  String _unit = 'PSI';
  String _tempState = 'cold';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedTyreId = widget.initialTyreId;
  }

  @override
  void dispose() {
    _pressureCtrl.dispose();
    _odoCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  TyreModel? _resolveTyre(List<TyreModel> tyres) {
    if (tyres.isEmpty) return null;
    if (_selectedTyreId != null) {
      for (final t in tyres) {
        if (t.id == _selectedTyreId) return t;
      }
    }
    return tyres.first;
  }

  ({String label, BadgeTone tone, String advice}) _evaluateLiveComparison(
    TyreModel tyre,
  ) {
    final raw = double.tryParse(_pressureCtrl.text.trim());
    if (raw == null || raw <= 0) {
      return (
        label: 'Enter Reading',
        tone: BadgeTone.info,
        advice: 'Compare actual pressure against manufacturer target.',
      );
    }

    final psi = UnitFormatter.toPsi(raw, unit: _unit);
    final target = tyre.targetPressurePsi;
    final diffPct = target > 0 ? ((psi - target) / target) * 100 : 0.0;

    if (diffPct <= -20) {
      return (
        label: 'Critically Low (${diffPct.toStringAsFixed(0)}%)',
        tone: BadgeTone.critical,
        advice: 'Unsafe pressure! Inflate before driving.',
      );
    }
    if (diffPct <= -10) {
      return (
        label: 'Low Pressure (${diffPct.toStringAsFixed(0)}%)',
        tone: BadgeTone.caution,
        advice: 'Top up to recommended target soon.',
      );
    }
    if (diffPct >= 25) {
      return (
        label: 'Critically High (+${diffPct.toStringAsFixed(0)}%)',
        tone: BadgeTone.critical,
        advice: 'Over-inflated! Release excess air safely.',
      );
    }
    if (diffPct >= 15) {
      return (
        label: 'High Pressure (+${diffPct.toStringAsFixed(0)}%)',
        tone: BadgeTone.caution,
        advice: 'Slightly over-inflated relative to cold target.',
      );
    }
    return (
      label: 'Optimal Range',
      tone: BadgeTone.optimal,
      advice: 'Within safe manufacturer operating range.',
    );
  }

  Future<void> _submit(TyreModel tyre) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final raw = double.parse(_pressureCtrl.text.trim());
      await ref.read(pressureRepositoryProvider).logPressure(
            tyreId: tyre.id,
            pressureValue: raw,
            measurementUnit: _unit,
            odometerKm: int.tryParse(_odoCtrl.text.trim()) ?? 0,
            temperatureState: _tempState,
            source: 'manual',
            note: _noteCtrl.text.trim(),
          );
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: 'Manual pressure reading saved for ${tyre.position}.',
        severity: SnackSeverity.success,
      );
      _pressureCtrl.clear();
      _noteCtrl.clear();
      setState(() => _saving = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = ErrorHandler.map(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(dashboardProvider);
    final vehicles = dashboard.vehicles;
    final vehicle = dashboard.selectedVehicle;
    final tyres = dashboard.tyres;
    final selectedTyre = _resolveTyre(tyres);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pressure Monitoring'),
        actions: [
          IconButton(
            tooltip: 'Pressure History & Analytics',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => context.push(AppRoutes.pressureHistory),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 680,
            child: vehicle == null || tyres.isEmpty
                ? AppEmptyState(
                    icon: Icons.speed_rounded,
                    title: vehicle == null
                        ? 'No Vehicle Selected'
                        : 'No Tyres Registered',
                    message:
                        'Select a vehicle and register at least one tyre to record pressure checks.',
                    actionLabel: 'Go to Vehicles',
                    onAction: () => context.go(AppRoutes.vehicles),
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Source transparency banner
                        AppCard(
                          backgroundColor: context.statusColors.infoContainer,
                          borderColor:
                              context.statusColors.info.withValues(alpha: 0.3),
                          child: Row(
                            children: [
                              Icon(
                                Icons.bluetooth_searching_rounded,
                                color: context.statusColors.info,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  'Manual gauge entry active (cameras cannot measure pressure). '
                                  'Bluetooth TPMS sensor sync is supported in schema & API.',
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: context.statusColors.info,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (_error != null) ...[
                          AppErrorBanner(
                            message: _error!,
                            onDismiss: () => setState(() => _error = null),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        AppCard(
                          padding: AppSpacing.cardPaddingLarge,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Vehicle selector
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: vehicle.id,
                                decoration: const InputDecoration(
                                  labelText: 'Vehicle',
                                ),
                                items: [
                                  for (final VehicleModel v in vehicles)
                                    DropdownMenuItem(
                                      value: v.id,
                                      child: Text('${v.name} (${v.plate})'),
                                    ),
                                ],
                                onChanged: _saving
                                    ? null
                                    : (id) async {
                                        if (id == null) return;
                                        await ref
                                            .read(dashboardProvider.notifier)
                                            .selectVehicle(id);
                                        setState(() => _selectedTyreId = null);
                                      },
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Tyre position selector
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: selectedTyre?.id,
                                decoration: const InputDecoration(
                                  labelText: 'Tyre position',
                                ),
                                items: [
                                  for (final t in tyres)
                                    DropdownMenuItem(
                                      value: t.id,
                                      child: Text(
                                        '${t.position} — ${t.brand} ${t.model}'.trim(),
                                      ),
                                    ),
                                ],
                                onChanged: _saving
                                    ? null
                                    : (id) =>
                                        setState(() => _selectedTyreId = id),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              if (selectedTyre != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color:
                                        context.colorScheme.surfaceContainerLow,
                                    borderRadius: AppRadius.button,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Recommended Target',
                                              style:
                                                  context.textTheme.labelSmall,
                                            ),
                                            Text(
                                              UnitFormatter.pressure(
                                                selectedTyre.targetPressurePsi,
                                                unit: _unit,
                                                decimals: 0,
                                              ),
                                              style: context
                                                  .textTheme.titleMedium
                                                  ?.copyWith(
                                                color: AppColors.green600,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Latest Saved',
                                              style:
                                                  context.textTheme.labelSmall,
                                            ),
                                            Text(
                                              selectedTyre.hasPressureReading
                                                  ? UnitFormatter.pressure(
                                                      selectedTyre
                                                          .currentPressurePsi,
                                                      unit: _unit,
                                                    )
                                                  : 'Not recorded',
                                              style: context
                                                  .textTheme.titleMedium
                                                  ?.copyWith(
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],

                              // Unit selector (PSI / bar / kPa)
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(
                                      value: 'PSI', label: Text('PSI')),
                                  ButtonSegment(
                                      value: 'bar', label: Text('bar')),
                                  ButtonSegment(
                                      value: 'kPa', label: Text('kPa')),
                                ],
                                selected: {_unit},
                                onSelectionChanged: (s) =>
                                    setState(() => _unit = s.first),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              AppTextField(
                                label: 'Measured pressure ($_unit)',
                                controller: _pressureCtrl,
                                hintText: _unit == 'bar'
                                    ? '2.25'
                                    : _unit == 'kPa'
                                        ? '228'
                                        : '33.0',
                                prefixIcon: Icons.speed_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                enabled: !_saving,
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  final val = double.tryParse(v ?? '');
                                  if (val == null || val <= 0) {
                                    return 'Enter a valid pressure reading';
                                  }
                                  final psi =
                                      UnitFormatter.toPsi(val, unit: _unit);
                                  if (psi < 5 || psi > 150) {
                                    return 'Out of realistic range (5–150 PSI)';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              if (selectedTyre != null) ...[
                                Builder(
                                  builder: (_) {
                                    final live =
                                        _evaluateLiveComparison(selectedTyre);
                                    return Row(
                                      children: [
                                        StatusBadge(
                                          label: live.label,
                                          tone: live.tone,
                                          compact: true,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            live.advice,
                                            style: context.textTheme.bodySmall,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],

                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(
                                    value: 'cold',
                                    label: Text('Cold Tyres'),
                                  ),
                                  ButtonSegment(
                                    value: 'warm',
                                    label: Text('Warm Tyres'),
                                  ),
                                ],
                                selected: {_tempState},
                                onSelectionChanged: (s) =>
                                    setState(() => _tempState = s.first),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              AppTextField(
                                label: 'Odometer reading (km)',
                                controller: _odoCtrl,
                                keyboardType: TextInputType.number,
                                enabled: !_saving,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppTextField(
                                label: 'Note (optional)',
                                controller: _noteCtrl,
                                hintText: 'Before highway trip',
                                enabled: !_saving,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              AppButton(
                                label: 'Save Pressure Reading',
                                icon: Icons.save_outlined,
                                variant: AppButtonVariant.accent,
                                fullWidth: true,
                                isLoading: _saving,
                                onPressed: selectedTyre == null
                                    ? null
                                    : () => _submit(selectedTyre),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppButton(
                          label: 'View Pressure History & Reports',
                          icon: Icons.analytics_outlined,
                          variant: AppButtonVariant.outlined,
                          fullWidth: true,
                          onPressed: () =>
                              context.push(AppRoutes.pressureHistory),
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
