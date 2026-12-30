import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../models/tyre_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';

/// Registration & editing screen for individual tyres (FL/FR/RL/RR/SPARE/SPARE_2).
class TyreFormScreen extends ConsumerStatefulWidget {
  const TyreFormScreen({
    super.key,
    required this.vehicleId,
    this.existingTyre,
    this.initialPosition,
  });

  final String vehicleId;
  final TyreModel? existingTyre;
  final String? initialPosition;

  @override
  ConsumerState<TyreFormScreen> createState() => _TyreFormScreenState();
}

class _TyreFormScreenState extends ConsumerState<TyreFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _brandCtrl = TextEditingController(
    text: widget.existingTyre?.brand ?? '',
  );
  late final _modelCtrl = TextEditingController(
    text: widget.existingTyre?.model ?? '',
  );
  late final _sizeCtrl = TextEditingController(
    text: widget.existingTyre?.sizeSpec ?? '',
  );
  late final _serialCtrl = TextEditingController(
    text: widget.existingTyre?.serialNumber ?? '',
  );
  late final _dotCtrl = TextEditingController(
    text: widget.existingTyre?.dotCode ?? '',
  );
  late final _initialTreadCtrl = TextEditingController(
    text: (widget.existingTyre?.initialTreadMm ?? 8.0).toStringAsFixed(1),
  );
  late final _targetPsiCtrl = TextEditingController(
    text: (widget.existingTyre?.targetPressurePsi ??
            _defaultPsiFor(widget.initialPosition ?? 'FL'))
        .toStringAsFixed(0),
  );
  late final _lifespanCtrl = TextEditingController(
    text: widget.existingTyre?.expectedLifespanKm?.toString() ?? '',
  );
  late final _installOdoCtrl = TextEditingController(
    text: (widget.existingTyre?.installedOdometerKm ??
            ref.read(dashboardProvider).selectedVehicle?.odometerKm ??
            0)
        .toString(),
  );

  late String _position =
      widget.existingTyre?.position ?? widget.initialPosition ?? 'FL';
  late String _category = widget.existingTyre?.category ??
      ((widget.initialPosition ?? '').startsWith('SPARE')
          ? 'spare_compact'
          : 'all_season');
  late DateTime _installedAt =
      widget.existingTyre?.installedAt ?? DateTime.now();

  bool _submitting = false;
  String? _error;

  bool get _isEditing => widget.existingTyre != null;

  static const _positions = [
    ('FL', 'Front Left (FL)'),
    ('FR', 'Front Right (FR)'),
    ('RL', 'Rear Left (RL)'),
    ('RR', 'Rear Right (RR)'),
    ('SPARE', 'Spare Tyre'),
    ('SPARE_2', 'Spare Tyre #2'),
  ];

  static const _categories = [
    ('all_season', 'All-Season'),
    ('summer', 'Summer'),
    ('winter', 'Winter'),
    ('all_terrain', 'All-Terrain'),
    ('highway', 'Highway'),
    ('performance', 'Performance'),
    ('spare_compact', 'Compact Spare'),
    ('other', 'Other'),
  ];

  double _defaultPsiFor(String pos) {
    final vehicle = ref.read(dashboardProvider).selectedVehicle;
    if (pos.startsWith('SPARE')) return vehicle?.recommendedSparePsi ?? 60;
    if (pos == 'FL' || pos == 'FR') return vehicle?.recommendedFrontPsi ?? 33;
    return vehicle?.recommendedRearPsi ?? 32;
  }

  @override
  void dispose() {
    _brandCtrl.dispose();
    _modelCtrl.dispose();
    _sizeCtrl.dispose();
    _serialCtrl.dispose();
    _dotCtrl.dispose();
    _initialTreadCtrl.dispose();
    _targetPsiCtrl.dispose();
    _lifespanCtrl.dispose();
    _installOdoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickInstallDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _installedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _installedAt = picked);
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final lifespan = int.tryParse(_lifespanCtrl.text.trim());
    final payload = <String, dynamic>{
      'position': _position,
      'brand': _brandCtrl.text.trim(),
      'model': _modelCtrl.text.trim(),
      'sizeSpec': _sizeCtrl.text.trim(),
      'serialNumber': _serialCtrl.text.trim().toUpperCase(),
      'category': _category,
      'installedAt': _installedAt.toUtc().toIso8601String(),
      'installedOdometerKm': double.tryParse(_installOdoCtrl.text.trim()) ?? 0,
      'initialTreadMm': double.parse(_initialTreadCtrl.text.trim()),
      'targetPressurePsi': double.parse(_targetPsiCtrl.text.trim()),
      'expectedLifespanKm': ?lifespan,
      if (_dotCtrl.text.trim().isNotEmpty)
        'dotCode': _dotCtrl.text.trim().toUpperCase(),
    };

    try {
      final repo = ref.read(tyreRepositoryProvider);
      if (_isEditing) {
        await repo.updateTyre(widget.existingTyre!.id, payload);
      } else {
        await repo.createTyre(widget.vehicleId, payload);
      }
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: _isEditing
            ? 'Tyre updated successfully.'
            : 'Tyre registered at $_position.',
        severity: SnackSeverity.success,
      );
      context.pop(true);
    } catch (error) {
      final mapped = ErrorHandler.map(error);
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = mapped.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('d MMM y').format(_installedAt);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Tyre' : 'Register Tyre'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 640,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _positions.any((p) => p.$1 == _position)
                                    ? _position
                                    : 'FL',
                                decoration: const InputDecoration(
                                  labelText: 'Position',
                                ),
                                items: [
                                  for (final pos in _positions)
                                    DropdownMenuItem(
                                      value: pos.$1,
                                      child: Text(pos.$2),
                                    ),
                                ],
                                onChanged: _submitting
                                    ? null
                                    : (val) {
                                        if (val == null) return;
                                        setState(() {
                                          _position = val;
                                          if (!_isEditing) {
                                            _targetPsiCtrl.text =
                                                _defaultPsiFor(val)
                                                    .toStringAsFixed(0);
                                          }
                                        });
                                      },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _category,
                                decoration: const InputDecoration(
                                  labelText: 'Category',
                                ),
                                items: [
                                  for (final cat in _categories)
                                    DropdownMenuItem(
                                      value: cat.$1,
                                      child: Text(cat.$2),
                                    ),
                                ],
                                onChanged: _submitting
                                    ? null
                                    : (val) => setState(
                                          () => _category = val ?? 'all_season',
                                        ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Tyre brand',
                                controller: _brandCtrl,
                                hintText: 'Michelin',
                                enabled: !_submitting,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Required'
                                        : null,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'Tyre model',
                                controller: _modelCtrl,
                                hintText: 'Primacy 4',
                                enabled: !_submitting,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Tyre size',
                                controller: _sizeCtrl,
                                hintText: '205/55 R16',
                                enabled: !_submitting,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Required'
                                        : null,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'Serial number',
                                controller: _serialCtrl,
                                hintText: 'SN-2026-001',
                                enabled: !_submitting,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Initial tread (mm)',
                                controller: _initialTreadCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                enabled: !_submitting,
                                validator: (v) {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n < 1.6 || n > 20) {
                                    return '1.6 – 20 mm';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'Target PSI',
                                controller: _targetPsiCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                enabled: !_submitting,
                                validator: (v) {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n < 10 || n > 120) {
                                    return '10 – 120 PSI';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Expected lifespan (km)',
                                controller: _lifespanCtrl,
                                hintText: 'Optional e.g. 60000',
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'DOT code (optional)',
                                controller: _dotCtrl,
                                hintText: 'DOT 4B7R 2324',
                                enabled: !_submitting,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Install odometer (km)',
                                controller: _installOdoCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Installation date',
                                    style: context.textTheme.labelMedium
                                        ?.copyWith(
                                      color: context.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs + 2),
                                  InkWell(
                                    borderRadius: AppRadius.input,
                                    onTap: _submitting ? null : _pickInstallDate,
                                    child: InputDecorator(
                                      decoration: const InputDecoration(
                                        suffixIcon: Icon(
                                          Icons.calendar_today_outlined,
                                          size: 18,
                                        ),
                                      ),
                                      child: Text(dateText),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AppButton(
                          label: _isEditing
                              ? 'Save Tyre Changes'
                              : 'Register Tyre',
                          icon: Icons.check_circle_outline_rounded,
                          variant: AppButtonVariant.accent,
                          fullWidth: true,
                          isLoading: _submitting,
                          onPressed: _submit,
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
