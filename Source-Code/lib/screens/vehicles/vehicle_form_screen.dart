
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/vehicle_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';

/// Complete vehicle registration & edit form supporting image upload,
/// validation, vehicle type, fuel type, odometer, and owner association.
class VehicleFormScreen extends ConsumerStatefulWidget {
  const VehicleFormScreen({super.key, this.existingVehicle});

  final VehicleModel? existingVehicle;

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends ConsumerState<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final _nameCtrl = TextEditingController(
    text: widget.existingVehicle?.name ?? '',
  );
  late final _plateCtrl = TextEditingController(
    text: widget.existingVehicle?.plate ?? '',
  );
  late final _makeCtrl = TextEditingController(
    text: widget.existingVehicle?.make ?? '',
  );
  late final _modelCtrl = TextEditingController(
    text: widget.existingVehicle?.model ?? '',
  );
  late final _yearCtrl = TextEditingController(
    text: (widget.existingVehicle?.year ?? DateTime.now().year).toString(),
  );
  late final _odoCtrl = TextEditingController(
    text: (widget.existingVehicle?.odometerKm ?? 0).toString(),
  );

  late String _vehicleType = widget.existingVehicle?.vehicleType ?? 'sedan';
  late String _fuelType = widget.existingVehicle?.fuelType ?? 'petrol';

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String _selectedMimeType = 'image/jpeg';

  bool _submitting = false;
  String? _error;

  bool get _isEditing => widget.existingVehicle != null;

  static const _vehicleTypes = [
    ('sedan', 'Sedan'),
    ('hatchback', 'Hatchback'),
    ('suv', 'SUV'),
    ('truck', 'Truck'),
    ('van', 'Van'),
    ('motorcycle', 'Motorcycle'),
    ('other', 'Other'),
  ];

  static const _fuelTypes = [
    ('petrol', 'Petrol'),
    ('diesel', 'Diesel'),
    ('electric', 'Electric (EV)'),
    ('hybrid', 'Hybrid'),
    ('cng', 'CNG'),
    ('lpg', 'LPG'),
    ('other', 'Other'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _plateCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    _odoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final lower = picked.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      if (mounted) {
        setState(() {
          _selectedImageBytes = bytes;
          _selectedImageName = picked.name;
          _selectedMimeType = mime;
        });
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Could not select image on this device.',
          severity: SnackSeverity.warning,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final payload = {
      'name': _nameCtrl.text.trim(),
      'plate': _plateCtrl.text.trim().toUpperCase(),
      'make': _makeCtrl.text.trim(),
      'model': _modelCtrl.text.trim(),
      'year': int.parse(_yearCtrl.text.trim()),
      'vehicleType': _vehicleType,
      'fuelType': _fuelType,
      'odometerKm': double.parse(_odoCtrl.text.trim()),
    };

    try {
      final repo = ref.read(vehicleRepositoryProvider);
      final saved = _isEditing
          ? (await repo.updateVehicle(widget.existingVehicle!.id, payload)).data
          : (await repo.createVehicle(payload)).data;

      var imageWarning = false;
      if (saved != null && _selectedImageBytes != null) {
        try {
          await repo.uploadVehicleImage(
            vehicleId: saved.id,
            bytes: _selectedImageBytes!,
            filename: _selectedImageName ?? 'vehicle.jpg',
            mimeType: _selectedMimeType,
          );
        } catch (_) {
          // Vehicle details are saved; image upload may fail if Cloudinary keys are unset locally
          imageWarning = true;
        }
      }

      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      if (!mounted) return;

      AppSnackBar.show(
        context,
        message: imageWarning
            ? 'Vehicle saved, but image upload failed (check Cloudinary config).'
            : _isEditing
                ? 'Vehicle updated successfully.'
                : 'Vehicle registered successfully.',
        severity: imageWarning ? SnackSeverity.warning : SnackSeverity.success,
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
    final existingUrl = widget.existingVehicle?.imageUrl ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Vehicle' : 'Register Vehicle'),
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

                  // Vehicle Image Picker Card
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Vehicle Photo',
                          style: context.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: AppRadius.button,
                          child: Container(
                            height: 168,
                            color: context.colorScheme.surfaceContainerLow,
                            child: _selectedImageBytes != null
                                ? Image.memory(
                                    _selectedImageBytes!,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  )
                                : existingUrl.isNotEmpty
                                    ? Image.network(
                                        existingUrl,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        errorBuilder: (_, _, _) =>
                                            const _ImagePlaceholder(),
                                      )
                                    : const _ImagePlaceholder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            AppButton(
                              label: 'Choose Photo',
                              icon: Icons.photo_library_outlined,
                              variant: AppButtonVariant.outlined,
                              height: 40,
                              onPressed: _submitting
                                  ? null
                                  : () => _pickImage(ImageSource.gallery),
                            ),
                            AppButton(
                              label: 'Take Photo',
                              icon: Icons.camera_alt_outlined,
                              variant: AppButtonVariant.outlined,
                              height: 40,
                              onPressed: _submitting
                                  ? null
                                  : () => _pickImage(ImageSource.camera),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Core Vehicle Info Card
                  AppCard(
                    padding: AppSpacing.cardPaddingLarge,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Vehicle name',
                          controller: _nameCtrl,
                          hintText: 'Daily Highway Sedan',
                          prefixIcon: Icons.badge_outlined,
                          enabled: !_submitting,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter at least 2 characters.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Registration number',
                          controller: _plateCtrl,
                          hintText: 'TN37AB1234',
                          prefixIcon: Icons.pin_outlined,
                          enabled: !_submitting,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Enter a valid registration number.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Manufacturer',
                                controller: _makeCtrl,
                                hintText: 'Honda',
                                enabled: !_submitting,
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Required'
                                        : null,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'Model',
                                controller: _modelCtrl,
                                hintText: 'Civic',
                                enabled: !_submitting,
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Required'
                                        : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Manufacturing year',
                                controller: _yearCtrl,
                                keyboardType: TextInputType.number,
                                enabled: !_submitting,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                validator: (v) {
                                  final yr = int.tryParse(v ?? '');
                                  if (yr == null ||
                                      yr < 1950 ||
                                      yr > DateTime.now().year + 1) {
                                    return 'Enter a valid year';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                label: 'Current odometer (km)',
                                controller: _odoCtrl,
                                keyboardType: TextInputType.number,
                                enabled: !_submitting,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                validator: (v) {
                                  final km = double.tryParse(v ?? '');
                                  if (km == null || km < 0) {
                                    return 'Invalid reading';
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
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _vehicleType,
                                decoration: const InputDecoration(
                                  labelText: 'Vehicle type',
                                ),
                                items: [
                                  for (final item in _vehicleTypes)
                                    DropdownMenuItem(
                                      value: item.$1,
                                      child: Text(item.$2),
                                    ),
                                ],
                                onChanged: _submitting
                                    ? null
                                    : (val) => setState(
                                          () => _vehicleType = val ?? 'sedan',
                                        ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _fuelType,
                                decoration: const InputDecoration(
                                  labelText: 'Fuel type',
                                ),
                                items: [
                                  for (final item in _fuelTypes)
                                    DropdownMenuItem(
                                      value: item.$1,
                                      child: Text(item.$2),
                                    ),
                                ],
                                onChanged: _submitting
                                    ? null
                                    : (val) => setState(
                                          () => _fuelType = val ?? 'petrol',
                                        ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AppButton(
                          label: _isEditing
                              ? 'Save Vehicle Changes'
                              : 'Register Vehicle',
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

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.directions_car_outlined,
          size: 46,
          color: AppColors.green500,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Add a photo of your vehicle (optional)',
          style: context.textTheme.bodySmall,
        ),
      ],
    );
  }
}
