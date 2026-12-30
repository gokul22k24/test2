import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/tyre_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_button.dart';
import '../common/app_dialog.dart';
import '../common/app_text_field.dart';

/// Shows a modal dialog to record a new pressure measurement directly against
/// `POST /api/v1/tyres/:tyreId/pressure-logs` and refreshes dashboard state.
Future<bool> showLogPressureDialog(
  BuildContext context,
  WidgetRef ref, {
  required TyreModel tyre,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _LogPressureDialog(tyre: tyre),
  );
  if (saved == true) {
    await ref.read(dashboardProvider.notifier).load(isRefresh: true);
    if (context.mounted) {
      AppSnackBar.show(
        context,
        message: 'Pressure recorded for ${tyre.position}.',
        severity: SnackSeverity.success,
      );
    }
    return true;
  }
  return false;
}

class _LogPressureDialog extends ConsumerStatefulWidget {
  const _LogPressureDialog({required this.tyre});

  final TyreModel tyre;

  @override
  ConsumerState<_LogPressureDialog> createState() => _LogPressureDialogState();
}

class _LogPressureDialogState extends ConsumerState<_LogPressureDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _psiCtrl = TextEditingController(
    text: widget.tyre.hasPressureReading
        ? widget.tyre.currentPressurePsi.toStringAsFixed(1)
        : widget.tyre.targetPressurePsi.toStringAsFixed(0),
  );
  late final _odoCtrl = TextEditingController(
    text: (ref.read(dashboardProvider).selectedVehicle?.odometerKm ?? 0)
        .toString(),
  );
  final _noteCtrl = TextEditingController();

  String _tempState = 'cold';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _psiCtrl.dispose();
    _odoCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(tyreRepositoryProvider).logPressure(
            tyreId: widget.tyre.id,
            pressurePsi: double.parse(_psiCtrl.text.trim()),
            odometerKm: int.tryParse(_odoCtrl.text.trim()) ?? 0,
            temperatureState: _tempState,
            note: _noteCtrl.text.trim(),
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
      title: Text('Log Pressure — ${widget.tyre.position}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(color: context.statusColors.critical),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppTextField(
                  label: 'Pressure (PSI)',
                  controller: _psiCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    if (n == null || n < 1 || n > 150) {
                      return 'Enter 1 – 150 PSI';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Odometer (km)',
                  controller: _odoCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'cold', label: Text('Cold')),
                    ButtonSegment(value: 'warm', label: Text('Warm')),
                  ],
                  selected: {_tempState},
                  onSelectionChanged: (s) =>
                      setState(() => _tempState = s.first),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Note (optional)',
                  controller: _noteCtrl,
                  hintText: 'Morning check before highway trip',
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
          label: 'Save',
          variant: AppButtonVariant.accent,
          height: 40,
          isLoading: _saving,
          onPressed: _save,
        ),
      ],
    );
  }
}
