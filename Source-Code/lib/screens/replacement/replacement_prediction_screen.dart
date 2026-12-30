import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/fleet_ops_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/trend_sparkline.dart';

/// Tyre Replacement Estimation screen displaying wear rates, remaining life,
/// reliability indicators, historical predictions, and safety disclaimers.
class ReplacementPredictionScreen extends ConsumerStatefulWidget {
  const ReplacementPredictionScreen({super.key});

  @override
  ConsumerState<ReplacementPredictionScreen> createState() =>
      _ReplacementPredictionScreenState();
}

class _ReplacementPredictionScreenState
    extends ConsumerState<ReplacementPredictionScreen> {
  List<ReplacementPredictionModel> _predictions = const [];
  bool _loading = true;
  String? _error;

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
    final threshold = ref.read(unitPreferencesProvider).regionalMinTreadMm;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await ref
          .read(fleetOpsRepositoryProvider)
          .fetchReplacementPredictions(
            vehicle.id,
            safetyThresholdMm: threshold,
          );
      if (mounted) {
        setState(() {
          _predictions = resp.data ?? const [];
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

  @override
  Widget build(BuildContext context) {
    final vehicle = ref.watch(dashboardProvider).selectedVehicle;
    final statusColors = context.statusColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Replacement Estimation')),
      body: SafeArea(
        child: vehicle == null
            ? const ResponsiveContainer(
                child: AppEmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'No Vehicle Selected',
                  message:
                      'Select a vehicle to view tyre replacement predictions.',
                ),
              )
            : _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : _predictions.isEmpty
                        ? const ResponsiveContainer(
                            child: AppEmptyState(
                              icon: Icons.tire_repair_outlined,
                              title: 'No Active Tyres',
                              message:
                                  'Register tyres and log manual tread readings to estimate replacement dates.',
                            ),
                          )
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
                                          statusColors.cautionContainer,
                                      borderColor: statusColors.caution,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(Icons.info_outline_rounded,
                                              color: statusColors.caution),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              _predictions.first.disclaimer,
                                              style:
                                                  context.textTheme.bodySmall,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    for (final p in _predictions) ...[
                                      _PredictionCard(prediction: p),
                                      const SizedBox(height: AppSpacing.md),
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

class _PredictionCard extends StatelessWidget {
  const _PredictionCard({required this.prediction});
  final ReplacementPredictionModel prediction;

  @override
  Widget build(BuildContext context) {
    final statusColors = context.statusColors;
    final usableSpan =
        (prediction.initialTreadMm - prediction.safetyThresholdMm)
            .clamp(0.5, 20.0);
    final remainingRatio =
        (prediction.remainingUsableMm / usableSpan).clamp(0.0, 1.0);

    final badgeTone = switch (prediction.status) {
      'critical' => BadgeTone.critical,
      'replace_soon' || 'approaching' => BadgeTone.caution,
      _ => BadgeTone.optimal,
    };

    final historyValues = prediction.history
        .where((h) => h.estimatedRemainingKm != null)
        .map((h) => h.estimatedRemainingKm!)
        .toList()
        .reversed
        .toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${prediction.position} • ${prediction.brand} ${prediction.model}',
                  style: context.textTheme.titleMedium,
                ),
              ),
              StatusBadge(
                label: prediction.status.replaceAll('_', ' ').toUpperCase(),
                tone: badgeTone,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: remainingRatio,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: badgeTone == BadgeTone.critical
                ? statusColors.critical
                : badgeTone == BadgeTone.caution
                    ? statusColors.caution
                    : AppColors.green500,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _StatPair(
                label: 'Current / Limit',
                value:
                    '${prediction.currentTreadMm.toStringAsFixed(1)} / ${prediction.safetyThresholdMm.toStringAsFixed(1)} mm',
              ),
              _StatPair(
                label: 'Est. Remaining',
                value: prediction.estimatedRemainingKm != null
                    ? '~${prediction.estimatedRemainingKm!.toStringAsFixed(0)} km'
                    : 'Needs more data',
              ),
              _StatPair(
                label: 'Est. Replacement Date',
                value: prediction.estimatedReplacementDate != null
                    ? DateFormat.yMMMd()
                        .format(prediction.estimatedReplacementDate!)
                    : 'Unknown',
              ),
              _StatPair(
                label: 'Reliability',
                value:
                    '${prediction.reliabilityLabel.toUpperCase()} (${(prediction.confidenceScore * 100).round()}%)',
              ),
            ],
          ),
          if (historyValues.length >= 2) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Remaining Life Prediction Trend (km)',
              style: context.textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 44,
              child: TrendSparkline(
                values: historyValues,
                accentColor: AppColors.green500,
              ),
            ),
          ],
          if (prediction.recommendations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final rec in prediction.recommendations)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('• $rec', style: context.textTheme.bodySmall),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatPair extends StatelessWidget {
  const _StatPair({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.bodySmall),
        Text(value, style: context.textTheme.titleSmall),
      ],
    );
  }
}
