import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import 'app_button.dart';

enum SnackSeverity { info, success, warning, error }

/// Reusable branded confirmation/info dialogs and floating snackbars.
abstract final class AppDialog {
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
    IconData icon = Icons.help_outline_rounded,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final status = dialogContext.statusColors;
        final accent = isDestructive ? status.critical : AppColors.green600;

        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(title, style: dialogContext.textTheme.titleLarge),
              ),
            ],
          ),
          content: Text(message, style: dialogContext.textTheme.bodyMedium),
          actions: [
            AppButton(
              label: cancelLabel,
              variant: AppButtonVariant.outlined,
              height: 42,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton(
              label: confirmLabel,
              variant: isDestructive
                  ? AppButtonVariant.danger
                  : AppButtonVariant.primary,
              height: 42,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  static Future<void> info(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Got it',
    IconData icon = Icons.info_outline_rounded,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: AppColors.green600),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message, style: dialogContext.textTheme.bodyMedium),
        actions: [
          AppButton(
            label: buttonLabel,
            height: 42,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }
}

abstract final class AppSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackSeverity severity = SnackSeverity.info,
  }) {
    final status = context.statusColors;
    final (icon, accent) = switch (severity) {
      SnackSeverity.success => (Icons.check_circle_rounded, status.optimal),
      SnackSeverity.warning => (Icons.warning_amber_rounded, status.caution),
      SnackSeverity.error => (Icons.error_outline_rounded, status.critical),
      SnackSeverity.info => (Icons.info_outline_rounded, status.info),
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
