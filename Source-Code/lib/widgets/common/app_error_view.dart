import 'package:material_ui/material_ui.dart';

import '../../models/app_exception.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import 'app_button.dart';

/// Full-area reusable error view with clear recovery action.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    this.title = 'Unable to load data',
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.errorType,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final AppErrorType? errorType;

  factory AppErrorView.fromException(
    AppException exception, {
    Key? key,
    VoidCallback? onRetry,
  }) {
    final title = switch (exception.type) {
      AppErrorType.network => 'Connection Unavailable',
      AppErrorType.timeout => 'Request Timed Out',
      AppErrorType.unauthorized => 'Session Expired',
      AppErrorType.server => 'Service Temporarily Unavailable',
      _ => 'Something Went Wrong',
    };
    return AppErrorView(
      key: key,
      title: title,
      message: exception.message,
      errorType: exception.type,
      onRetry: onRetry,
    );
  }

  IconData get _icon => switch (errorType) {
        AppErrorType.network => Icons.wifi_off_rounded,
        AppErrorType.timeout => Icons.schedule_rounded,
        AppErrorType.unauthorized => Icons.lock_outline_rounded,
        _ => Icons.error_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: status.criticalContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, size: 30, color: status.critical),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: retryLabel,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact inline error banner for forms and screen headers.
class AppErrorBanner extends StatelessWidget {
  const AppErrorBanner({
    super.key,
    required this.message,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: status.criticalContainer,
        borderRadius: AppRadius.button,
        border: Border.all(color: status.critical.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: status.critical),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: context.textTheme.bodySmall?.copyWith(
                color: status.critical,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 18, color: status.critical),
              tooltip: 'Dismiss',
            ),
        ],
      ),
    );
  }
}
