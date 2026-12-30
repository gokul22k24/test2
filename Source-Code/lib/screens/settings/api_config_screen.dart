import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/api_constants.dart';
import '../../providers/core_providers.dart';
import '../../services/api_config.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Displays public API endpoint configuration and live backend health status
/// (Backend, MongoDB, Cloudinary, Firebase, AI Service). No private secrets
/// are ever stored or displayed in the mobile app.
class ApiConfigScreen extends ConsumerStatefulWidget {
  const ApiConfigScreen({super.key});

  @override
  ConsumerState<ApiConfigScreen> createState() => _ApiConfigScreenState();
}

class _ApiConfigScreenState extends ConsumerState<ApiConfigScreen> {
  late final TextEditingController _urlCtrl =
      TextEditingController(text: ApiConfig.baseUrl);
  bool _checking = false;
  int? _latencyMs;
  String? _error;
  Map<String, dynamic>? _health;

  @override
  void initState() {
    super.initState();
    Future.microtask(_checkConnection);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkConnection() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    final sw = Stopwatch()..start();
    try {
      final resp = await ref.read(apiClientProvider).get<Map<String, dynamic>>(
            ApiConstants.health,
            fromData: (raw) => raw as Map<String, dynamic>,
          );
      sw.stop();
      if (mounted) {
        setState(() {
          _health = resp.data;
          _latencyMs = sw.elapsedMilliseconds;
          _checking = false;
        });
      }
    } catch (e) {
      sw.stop();
      if (mounted) {
        setState(() {
          _error = ErrorHandler.map(e).message;
          _health = null;
          _latencyMs = null;
          _checking = false;
        });
      }
    }
  }

  Future<void> _applyUrl() async {
    final next = _urlCtrl.text.trim();
    if (!next.startsWith('http://') && !next.startsWith('https://')) {
      AppSnackBar.show(
        context,
        message: 'URL must start with http:// or https://',
        severity: SnackSeverity.warning,
      );
      return;
    }
    await ref.read(localStorageServiceProvider).saveApiBaseUrl(next);
    ref.read(apiClientProvider).updateBaseUrl(next);
    await _checkConnection();
  }

  @override
  Widget build(BuildContext context) {
    final services =
        _health?['services'] as Map<String, dynamic>? ?? const {};
    final dbStatus = _health?['database'] as String? ?? 'unknown';
    final isConnected = _health != null && _error == null;

    return Scaffold(
      appBar: AppBar(title: const Text('API Configuration & Status')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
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
                            'Backend API Connection',
                            style: context.textTheme.titleMedium,
                          ),
                          StatusBadge(
                            label: _checking
                                ? 'CHECKING'
                                : isConnected
                                    ? 'CONNECTED'
                                    : 'OFFLINE',
                            tone: _checking
                                ? BadgeTone.info
                                : isConnected
                                    ? BadgeTone.optimal
                                    : BadgeTone.critical,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _urlCtrl,
                        label: 'Backend API Base URL',
                        hintText: 'http://10.101.130.101:5000',
                        keyboardType: TextInputType.url,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Test & Save URL',
                              icon: Icons.wifi_tethering_rounded,
                              isLoading: _checking,
                              onPressed: _applyUrl,
                            ),
                          ),
                        ],
                      ),
                      if (_latencyMs != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Response latency: ${_latencyMs}ms',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: AppColors.green600,
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _error!,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: context.statusColors.critical,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Backend Service Health',
                    style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: [
                      _ServiceStatusRow(
                        name: 'MongoDB Database',
                        status: dbStatus,
                        healthy: dbStatus == 'connected',
                      ),
                      const Divider(),
                      _ServiceStatusRow(
                        name: 'Cloudinary Image Storage',
                        status: services['cloudinary'] as String? ?? 'unknown',
                        healthy: services['cloudinary'] == 'configured',
                      ),
                      const Divider(),
                      _ServiceStatusRow(
                        name: 'Firebase Cloud Messaging',
                        status: services['firebase'] as String? ?? 'unknown',
                        healthy: services['firebase'] == 'configured',
                      ),
                      const Divider(),
                      _ServiceStatusRow(
                        name: 'AI Image Analysis Service',
                        status: services['aiService'] as String? ?? 'unknown',
                        healthy: services['aiService'] == 'configured',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lock_outline_rounded,
                          color: AppColors.green600),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Security Note: MongoDB credentials, JWT secrets, Cloudinary API secrets, Firebase private keys, and AI service keys are stored strictly on the backend and never included in the APK.',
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
    );
  }
}

class _ServiceStatusRow extends StatelessWidget {
  const _ServiceStatusRow({
    required this.name,
    required this.status,
    required this.healthy,
  });

  final String name;
  final String status;
  final bool healthy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: context.textTheme.titleSmall),
          StatusBadge(
            label: status.toUpperCase(),
            tone: healthy ? BadgeTone.optimal : BadgeTone.caution,
            compact: true,
          ),
        ],
      ),
    );
  }
}
