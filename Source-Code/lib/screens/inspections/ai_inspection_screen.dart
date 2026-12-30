import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../models/telemetry_models.dart';
import '../../models/tyre_model.dart';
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
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// AI Tyre Tread & Damage Inspection capture screen with history.
class AiInspectionScreen extends ConsumerStatefulWidget {
  const AiInspectionScreen({super.key});

  @override
  ConsumerState<AiInspectionScreen> createState() => _AiInspectionScreenState();
}

class _AiInspectionScreenState extends ConsumerState<AiInspectionScreen> {
  final _picker = ImagePicker();

  String? _selectedTyreId;
  String _inspectionType = 'tread';
  Uint8List? _imageBytes;
  String? _imageName;
  String _mimeType = 'image/jpeg';

  bool _analyzing = false;
  String? _error;
  List<AiAnalysisResult> _history = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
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

  Future<void> _loadHistory() async {
    final tyre = _resolveTyre(ref.read(dashboardProvider).tyres);
    if (tyre == null) return;
    try {
      final res = await ref
          .read(inspectionRepositoryProvider)
          .fetchTyreAiAnalyses(tyre.id);
      if (mounted) {
        setState(() => _history = res.data ?? const []);
      }
    } catch (_) {}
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
          _imageBytes = bytes;
          _imageName = picked.name;
          _mimeType = mime;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Could not access camera or gallery on this device.',
          severity: SnackSeverity.warning,
        );
      }
    }
  }

  Future<void> _runAnalysis(TyreModel tyre) async {
    if (_analyzing || _imageBytes == null) return;
    setState(() {
      _analyzing = true;
      _error = null;
    });

    try {
      final res = await ref.read(inspectionRepositoryProvider).uploadAndAnalyze(
            tyreId: tyre.id,
            bytes: _imageBytes!,
            filename: _imageName ?? 'tyre.jpg',
            mimeType: _mimeType,
            inspectionType: _inspectionType,
            odometerKm:
                ref.read(dashboardProvider).selectedVehicle?.odometerKm,
          );
      await ref.read(dashboardProvider.notifier).load(isRefresh: true);
      await _loadHistory();
      if (!mounted) return;
      setState(() => _analyzing = false);

      if (res.data != null) {
        context.push(
          AppRoutes.aiResult,
          extra: {'result': res.data!, 'bytes': _imageBytes},
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _analyzing = false;
          _error = ErrorHandler.map(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(dashboardProvider);
    final tyres = dashboard.tyres;
    final selectedTyre = _resolveTyre(tyres);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Tyre Inspection')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
            child: tyres.isEmpty
                ? AppEmptyState(
                    icon: Icons.document_scanner_outlined,
                    title: 'No Tyres Registered',
                    message: 'Register a tyre first to run AI tread & damage analysis.',
                    actionLabel: 'Go to Vehicles',
                    onAction: () => context.go(AppRoutes.vehicles),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        backgroundColor: context.statusColors.cautionContainer,
                        borderColor:
                            context.statusColors.caution.withValues(alpha: 0.4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: context.statusColors.caution,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'AI analysis is an assistance tool for visible wear & damage. '
                                'Uncalibrated photos cannot measure exact tread depth in mm.',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: context.statusColors.caution,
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
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedTyre?.id,
                              decoration: const InputDecoration(
                                labelText: 'Tyre to inspect',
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
                              onChanged: _analyzing
                                  ? null
                                  : (id) {
                                      setState(() => _selectedTyreId = id);
                                      _loadHistory();
                                    },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'tread',
                                  label: Text('Tread'),
                                ),
                                ButtonSegment(
                                  value: 'sidewall',
                                  label: Text('Sidewall'),
                                ),
                                ButtonSegment(
                                  value: 'damage',
                                  label: Text('Damage'),
                                ),
                              ],
                              selected: {_inspectionType},
                              onSelectionChanged: (s) =>
                                  setState(() => _inspectionType = s.first),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: AppRadius.button,
                              child: Container(
                                height: 200,
                                color: context.colorScheme.surfaceContainerLow,
                                child: _imageBytes != null
                                    ? Image.memory(
                                        _imageBytes!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.center_focus_strong_outlined,
                                            size: 48,
                                            color: AppColors.green500,
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Text(
                                            'Hold camera 15–20 cm away in good light',
                                            style: context.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                AppButton(
                                  label: 'Capture Photo',
                                  icon: Icons.camera_alt_outlined,
                                  variant: AppButtonVariant.outlined,
                                  height: 42,
                                  onPressed: _analyzing
                                      ? null
                                      : () => _pickImage(ImageSource.camera),
                                ),
                                AppButton(
                                  label: 'Upload Image',
                                  icon: Icons.photo_library_outlined,
                                  variant: AppButtonVariant.outlined,
                                  height: 42,
                                  onPressed: _analyzing
                                      ? null
                                      : () => _pickImage(ImageSource.gallery),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Run AI Analysis',
                              icon: Icons.auto_awesome_outlined,
                              variant: AppButtonVariant.accent,
                              fullWidth: true,
                              isLoading: _analyzing,
                              onPressed:
                                  (_imageBytes == null || selectedTyre == null)
                                      ? null
                                      : () => _runAnalysis(selectedTyre),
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
                              'AI Analysis History',
                              style: context.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (_history.isEmpty)
                              Text(
                                'No AI scans recorded for this tyre yet.',
                                style: context.textTheme.bodySmall,
                              )
                            else
                              for (final item in _history)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  leading: Icon(
                                    item.isCriticalSafetyRisk
                                        ? Icons.dangerous_rounded
                                        : Icons.document_scanner_outlined,
                                    color: item.isCriticalSafetyRisk
                                        ? context.statusColors.critical
                                        : AppColors.green500,
                                  ),
                                  title: Text(
                                    item.treadObservation,
                                    style: context.textTheme.titleSmall,
                                  ),
                                  subtitle: Text(
                                    '${DateFormat('d MMM y, HH:mm').format(item.analysisDate)} • '
                                    '${(item.confidenceScore * 100).round()}% confidence',
                                    style: context.textTheme.bodySmall,
                                  ),
                                  trailing: StatusBadge(
                                    label: item.isCriticalSafetyRisk
                                        ? 'CRITICAL'
                                        : item.treadCondition.toUpperCase(),
                                    tone: item.isCriticalSafetyRisk
                                        ? BadgeTone.critical
                                        : BadgeTone.info,
                                    compact: true,
                                  ),
                                  onTap: () => context.push(
                                    AppRoutes.aiResult,
                                    extra: {'result': item},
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
    );
  }
}
