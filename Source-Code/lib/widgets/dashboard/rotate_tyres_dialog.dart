import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_button.dart';
import '../common/app_dialog.dart';
import '../common/app_text_field.dart';

enum _RotationPattern { frontToRear, crossX, rearCross }

/// Executes an atomic tyre rotation via `POST /api/v1/vehicles/:id/maintenance`
/// and records `positionHistory` entries on every rotated tyre in MongoDB.
Future<bool> showRotateTyresDialog(
  BuildContext context,
  WidgetRef ref, {
  required String vehicleId,
  required int currentOdometerKm,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _RotateTyresDialog(
      vehicleId: vehicleId,
      currentOdometerKm: currentOdometerKm,
    ),
  );
  if (saved == true) {
    await ref.read(dashboardProvider.notifier).load(isRefresh: true);
    if (context.mounted) {
      AppSnackBar.show(
        context,
        message: 'Tyres rotated and position history updated.',
        severity: SnackSeverity.success,
      );
    }
    return true;
  }
  return false;
}

class _RotateTyresDialog extends ConsumerStatefulWidget {
  const _RotateTyresDialog({
    required this.vehicleId,
    required this.currentOdometerKm,
  });

  final String vehicleId;
  final int currentOdometerKm;

  @override
  ConsumerState<_RotateTyresDialog> createState() => _RotateTyresDialogState();
}

class _RotateTyresDialogState extends ConsumerState<_RotateTyresDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _odoCtrl =
      TextEditingController(text: '${widget.currentOdometerKm}');
  final _notesCtrl = TextEditingController();

  _RotationPattern _pattern = _RotationPattern.frontToRear;
  bool _saving = false;
  String? _error;

  Map<String, String> get _positionMap => switch (_pattern) {
        _RotationPattern.frontToRear => const {
            'FL': 'RL',
            'FR': 'RR',
            'RL': 'FL',
            'RR': 'FR',
          },
        _RotationPattern.crossX => const {
            'FL': 'RR',
            'FR': 'RL',
            'RL': 'FR',
            'RR': 'FL',
          },
        _RotationPattern.rearCross => const {
            'RL': 'FL',
            'RR': 'FR',
            'FL': 'RR',
            'FR': 'RL',
          },
      };

  String _patternLabel(_RotationPattern p) => switch (p) {
        _RotationPattern.frontToRear => 'Front ↔ Rear (FL↔RL, FR↔RR)',
        _RotationPattern.crossX => 'X-Cross Pattern (FL↔RR, FR↔RL)',
        _RotationPattern.rearCross => 'Rear-to-Front Cross',
      };

  @override
  void dispose() {
    _odoCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(maintenanceRepositoryProvider).createLog(
        widget.vehicleId,
        {
          'type': 'rotation',
          'positionMap': _positionMap,
          'odometerKm': double.tryParse(_odoCtrl.text.trim()) ??
              widget.currentOdometerKm,
          'notes': _notesCtrl.text.trim().isNotEmpty
              ? _notesCtrl.text.trim()
              : _patternLabel(_pattern),
        },
      );
      if (mounted) Navigator.of(context).pop(true);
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
    return AlertDialog(
      title: const Text('Rotate Tyres'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(color: context.statusColors.critical),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                DropdownButtonFormField<_RotationPattern>(
                  isExpanded: true,
                  initialValue: _pattern,
                  decoration: const InputDecoration(
                    labelText: 'Rotation pattern',
                  ),
                  items: [
                    for (final p in _RotationPattern.values)
                      DropdownMenuItem(
                        value: p,
                        child: Text(_patternLabel(p)),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (v) {
                          if (v != null) setState(() => _pattern = v);
                        },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Odometer reading (km)',
                  controller: _odoCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Notes (optional)',
                  controller: _notesCtrl,
                  hintText: 'Service center or balance notes',
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.outlined,
          height: 40,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton(
          label: 'Apply Rotation',
          variant: AppButtonVariant.accent,
          icon: Icons.sync_rounded,
          height: 40,
          isLoading: _saving,
          onPressed: _submit,
        ),
      ],
    );
  }
}
