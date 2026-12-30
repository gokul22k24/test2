import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../models/dashboard_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';

/// Comprehensive Maintenance History screen supporting 8 categories,
/// category/date filtering, expense summaries, CRUD, and receipt uploads.
class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen> {
  final _picker = ImagePicker();
  String _selectedCategory = '';
  List<MaintenanceItem> _logs = const [];
  bool _loading = true;
  String? _error;

  static const _categories = [
    ('', 'All'),
    ('rotation', 'Tyre Rotation'),
    ('alignment', 'Wheel Alignment'),
    ('balancing', 'Wheel Balancing'),
    ('puncture_repair', 'Puncture Repair'),
    ('replacement', 'Tyre Replacement'),
    ('pressure_inspection', 'Pressure Inspection'),
    ('tread_inspection', 'Tread Inspection'),
    ('servicing', 'Tyre Servicing'),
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
      final resp = await ref.read(maintenanceRepositoryProvider).fetchLogs(
            vehicle.id,
            type: _selectedCategory.isEmpty ? null : _selectedCategory,
          );
      if (mounted) {
        setState(() {
          _logs = resp.data ?? const [];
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

  Future<void> _openForm({MaintenanceItem? existing}) async {
    final dash = ref.read(dashboardProvider);
    final vehicle = dash.selectedVehicle;
    if (vehicle == null) return;

    var type = existing?.type ?? 'rotation';
    if (!_categories.any((c) => c.$1 == type)) type = 'servicing';
    final odoCtrl = TextEditingController(
      text: (existing?.odometerKm ?? vehicle.odometerKm).toString(),
    );
    final centerCtrl = TextEditingController(text: existing?.serviceCenter ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final costCtrl =
        TextEditingController(text: (existing?.cost ?? 0).toStringAsFixed(0));
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String? selectedTyreId =
        existing?.tyreIds.isNotEmpty == true ? existing!.tyreIds.first : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
              existing == null ? 'Add Maintenance Record' : 'Edit Maintenance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .where((c) => c.$1.isNotEmpty)
                      .map((c) => DropdownMenuItem(
                            value: c.$1,
                            child: Text(c.$2),
                          ))
                      .toList(),
                  onChanged: (v) => setLocal(() => type = v ?? 'rotation'),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (dash.tyres.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: selectedTyreId,
                    decoration:
                        const InputDecoration(labelText: 'Tyre (optional)'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All / Vehicle-wide'),
                      ),
                      ...dash.tyres.map((t) => DropdownMenuItem<String?>(
                            value: t.id,
                            child: Text('${t.position} • ${t.brand}'),
                          )),
                    ],
                    onChanged: (v) => setLocal(() => selectedTyreId = v),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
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
                  controller: descCtrl,
                  label: 'Description',
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: costCtrl,
                  label: 'Total Expense',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.sm),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final body = <String, dynamic>{
        'type': type,
        'odometerKm': int.tryParse(odoCtrl.text.trim()) ?? vehicle.odometerKm,
        'serviceCenter': centerCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'cost': double.tryParse(costCtrl.text.trim()) ?? 0,
        'notes': notesCtrl.text.trim(),
        if (selectedTyreId != null) 'tyreIds': [selectedTyreId],
      };
      try {
        final repo = ref.read(maintenanceRepositoryProvider);
        if (existing == null) {
          await repo.createLog(vehicle.id, body);
        } else {
          await repo.updateLog(existing.id, body);
        }
        await _load();
        if (mounted) {
          AppSnackBar.show(
            context,
            message: existing == null
                ? 'Maintenance record added.'
                : 'Maintenance record updated.',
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

  Future<void> _uploadReceipt(MaintenanceItem item) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (file == null || !mounted) return;
    try {
      final bytes = await file.readAsBytes();
      await ref
          .read(maintenanceRepositoryProvider)
          .uploadReceipt(item.id, bytes, file.name);
      await _load();
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Receipt uploaded.',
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

  Future<void> _deleteLog(MaintenanceItem item) async {
    final ok = await AppDialog.confirm(
      context,
      title: 'Delete Maintenance Record?',
      message: 'Remove this ${item.type} record from history?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(maintenanceRepositoryProvider).deleteLog(item.id);
      await _load();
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

  @override
  Widget build(BuildContext context) {
    final vehicle = ref.watch(dashboardProvider).selectedVehicle;
    final totalExpense = _logs.fold<double>(0, (sum, e) => sum + e.cost);

    return Scaffold(
      appBar: AppBar(title: const Text('Maintenance & Service')),
      floatingActionButton: vehicle == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Record'),
            ),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.build_rounded,
                  title: 'No Vehicle Selected',
                  message: 'Select a vehicle to view maintenance history.',
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      0,
                    ),
                    child: AppCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total Expense',
                                  style: context.textTheme.bodySmall),
                              Text(
                                '₹${totalExpense.toStringAsFixed(0)}',
                                style: context.textTheme.titleLarge?.copyWith(
                                  color: AppColors.green600,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Records',
                                  style: context.textTheme.bodySmall),
                              Text('${_logs.length}',
                                  style: context.textTheme.titleLarge),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: _categories
                          .map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(c.$2),
                                selected: _selectedCategory == c.$1,
                                onSelected: (_) {
                                  setState(() => _selectedCategory = c.$1);
                                  _load();
                                },
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _error != null
                            ? AppErrorView(message: _error!, onRetry: _load)
                            : _logs.isEmpty
                                ? const ResponsiveContainer(
                                    child: AppEmptyState(
                                      icon: Icons.build_rounded,
                                      title: 'No Maintenance Records',
                                      message:
                                          'Tap "Add Record" to log rotations, alignments, repairs, or inspections.',
                                    ),
                                  )
                                : RefreshIndicator(
                                    onRefresh: _load,
                                    child: ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                        AppSpacing.lg,
                                        AppSpacing.sm,
                                        AppSpacing.lg,
                                        96,
                                      ),
                                      itemCount: _logs.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: AppSpacing.sm),
                                      itemBuilder: (context, index) {
                                        final item = _logs[index];
                                        return AppCard(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${item.type.replaceAll('_', ' ').toUpperCase()} • ${item.odometerKm} km',
                                                      style: context.textTheme
                                                          .titleSmall,
                                                    ),
                                                  ),
                                                  Text(
                                                    '₹${item.cost.toStringAsFixed(0)}',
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
                                                '${DateFormat.yMMMd().format(item.performedAt)}${item.serviceCenter?.isNotEmpty == true ? ' • ${item.serviceCenter}' : ''}',
                                                style:
                                                    context.textTheme.bodySmall,
                                              ),
                                              if (item.description?.isNotEmpty ==
                                                  true) ...[
                                                const SizedBox(height: 4),
                                                Text(item.description!,
                                                    style: context
                                                        .textTheme.bodyMedium),
                                              ],
                                              if (item.receiptUrl != null) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Receipt attached',
                                                  style: context
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                          color: AppColors
                                                              .green600),
                                                ),
                                              ],
                                              const SizedBox(height: 8),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  TextButton.icon(
                                                    onPressed: () =>
                                                        _uploadReceipt(item),
                                                    icon: const Icon(
                                                        Icons.receipt_long,
                                                        size: 16),
                                                    label:
                                                        const Text('Receipt'),
                                                  ),
                                                  TextButton.icon(
                                                    onPressed: () =>
                                                        _openForm(
                                                            existing: item),
                                                    icon: const Icon(
                                                        Icons.edit_outlined,
                                                        size: 16),
                                                    label: const Text('Edit'),
                                                  ),
                                                  TextButton.icon(
                                                    onPressed: () =>
                                                        _deleteLog(item),
                                                    icon: const Icon(
                                                        Icons.delete_outline,
                                                        size: 16),
                                                    label: const Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                  ),
                ],
              ),
      ),
    );
  }
}
