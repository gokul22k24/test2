import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../constants/unit_formatter.dart';
import '../../models/telemetry_models.dart';
import '../../models/tyre_model.dart';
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
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/trend_sparkline.dart';

/// Manual Tread Depth Monitoring screen (strictly separated from AI photo scans)
/// supporting inner/center/outer uneven-wear detection and regional thresholds.
class TreadMonitorScreen extends ConsumerStatefulWidget {
  const TreadMonitorScreen({super.key});

  @override
  ConsumerState<TreadMonitorScreen> createState() => _TreadMonitorScreenState();
}

class _TreadMonitorScreenState extends ConsumerState<TreadMonitorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _depthCtrl = TextEditingController();
  final _innerCtrl = TextEditingController();
  final _centerCtrl = TextEditingController();
  final _outerCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _selectedTyreId;
  bool _multiZone = false;
  bool _saving = false;
  bool _loadingHistory = false;
  String? _error;
  List<TreadRecordModel> _records = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRecords());
  }

  @override
  void dispose() {
    _depthCtrl.dispose();
    _innerCtrl.dispose();
    _centerCtrl.dispose();
    _outerCtrl.dispose();
    _notesCtrl.dispose();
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

  Future<void> _loadRecords() async {
    final tyre = _resolveTyre(ref.read(dashboardProvider).tyres);
    if (tyre == null) return;
    setState(() => _loadingHistory = true);
    try {
      final res =
          await ref.read(treadRepositoryProvider).fetchTreadRecords(tyre.id);
      if (mounted) {
        setState(() {
          _records = res.data ?? const [];
          _loadingHistory = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _submit(TyreModel tyre, double regionalMinMm) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(treadRepositoryProvider).createTreadRecord(
            tyreId: tyre.id,
            treadDepthMm: double.parse(_depthCtrl.text.trim()),
            innerDepthMm:
                _multiZone ? double.tryParse(_innerCtrl.text.trim()) : null,
            centerDepthMm:
                _multiZone ? double.tryParse(_centerCtrl.text.trim()) : null,
            outerDepthMm:
                _multiZone ? double.tryParse(_outerCtrl.text.trim()) : null,
            regionalMinMm: regionalMinMm,
            odometerKm:
                ref.read(dashboardProvider).selectedVehicle?.odometerKm ?? 0,
            notes: _notesCtrl.text.trim(),
          );
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      await _loadRecords();
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: 'Manual tread depth saved for ${tyre.position}.',
        severity: SnackSeverity.success,
      );
      _depthCtrl.clear();
      _innerCtrl.clear();
      _centerCtrl.clear();
      _outerCtrl.clear();
      _notesCtrl.clear();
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
    final units = ref.watch(unitPreferencesProvider);
    final tyres = dashboard.tyres;
    final selectedTyre = _resolveTyre(tyres);
    final regionalMin = units.regionalMinTreadMm;

    final chartValues =
        _records.reversed.map((r) => r.treadDepthMm).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tread Depth Monitoring')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
            child: tyres.isEmpty
                ? AppEmptyState(
                    icon: Icons.layers_outlined,
                    title: 'No Tyres Registered',
                    message:
                        'Register tyres for your vehicle before logging tread gauge depths.',
                    actionLabel: 'Go to Vehicles',
                    onAction: () => context.go(AppRoutes.vehicles),
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppCard(
                          backgroundColor: context.statusColors.infoContainer,
                          borderColor:
                              context.statusColors.info.withValues(alpha: 0.3),
                          child: Text(
                            'Physical tread gauge measurements are stored separately from AI photo assessments. '
                            'Regional legal safety threshold: ${regionalMin.toStringAsFixed(1)} mm (configurable in Settings).',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: context.statusColors.info,
                              fontWeight: FontWeight.w600,
                            ),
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
                                onChanged: (id) {
                                  setState(() => _selectedTyreId = id);
                                  _loadRecords();
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              if (selectedTyre != null) ...[
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusBadge(
                                      label:
                                          'Current: ${UnitFormatter.treadMm(selectedTyre.currentTreadMm)}',
                                      tone: selectedTyre.currentTreadMm <=
                                              regionalMin
                                          ? BadgeTone.critical
                                          : selectedTyre.currentTreadMm <=
                                                  regionalMin + 1.4
                                              ? BadgeTone.caution
                                              : BadgeTone.optimal,
                                    ),
                                    StatusBadge(
                                      label:
                                          'Wear: ${selectedTyre.wearPercent.toStringAsFixed(0)}%',
                                      tone: BadgeTone.info,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              AppTextField(
                                label: 'Tread depth (mm)',
                                controller: _depthCtrl,
                                hintText: 'e.g. 5.8',
                                prefixIcon: Icons.straighten_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                enabled: !_saving,
                                validator: (v) {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n < 0 || n > 25) {
                                    return 'Enter 0 – 25 mm';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Measure inner / center / outer zones',
                                  style: context.textTheme.titleSmall,
                                ),
                                subtitle: Text(
                                  'Detects uneven wear when zones differ by ≥ 1.5 mm',
                                  style: context.textTheme.bodySmall,
                                ),
                                value: _multiZone,
                                onChanged: (v) =>
                                    setState(() => _multiZone = v),
                              ),
                              if (_multiZone) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: AppTextField(
                                        label: 'Inner (mm)',
                                        controller: _innerCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: AppTextField(
                                        label: 'Center (mm)',
                                        controller: _centerCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: AppTextField(
                                        label: 'Outer (mm)',
                                        controller: _outerCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              AppTextField(
                                label: 'Notes (optional)',
                                controller: _notesCtrl,
                                hintText: 'Digital tread gauge check',
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              AppButton(
                                label: 'Save Tread Measurement',
                                icon: Icons.save_outlined,
                                variant: AppButtonVariant.accent,
                                fullWidth: true,
                                isLoading: _saving,
                                onPressed: selectedTyre == null
                                    ? null
                                    : () => _submit(selectedTyre, regionalMin),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tread Depth History Chart',
                                style: context.textTheme.titleMedium,
                              ),
                              Text(
                                'Regional safety limit: ${regionalMin.toStringAsFixed(1)} mm',
                                style: context.textTheme.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TrendSparkline(
                                values: chartValues,
                                referenceValue: regionalMin,
                                accentColor: AppColors.green500,
                                unit: ' mm',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Previous Tread Records',
                                style: context.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              if (_loadingHistory)
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(),
                                )
                              else if (_records.isEmpty)
                                Text(
                                  'No manual tread records logged for this tyre yet.',
                                  style: context.textTheme.bodySmall,
                                )
                              else
                                for (final r in _records)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    leading: Icon(
                                      r.unevenWearDetected
                                          ? Icons.warning_amber_rounded
                                          : Icons.straighten_rounded,
                                      color: r.treadDepthMm <= regionalMin
                                          ? context.statusColors.critical
                                          : r.unevenWearDetected
                                              ? context.statusColors.caution
                                              : AppColors.green500,
                                    ),
                                    title: Text(
                                      '${UnitFormatter.treadMm(r.treadDepthMm)} • '
                                      '${r.wearPercentage.toStringAsFixed(0)}% worn',
                                      style: context.textTheme.titleSmall,
                                    ),
                                    subtitle: Text(
                                      '${DateFormat('d MMM y').format(r.inspectionDate)}'
                                      '${r.unevenWearDetected ? ' • Uneven (${r.wearType})' : ''}',
                                      style: context.textTheme.bodySmall,
                                    ),
                                  ),
                            ],
                          ),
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
