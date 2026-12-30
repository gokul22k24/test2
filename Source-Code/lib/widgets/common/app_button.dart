import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';

enum AppButtonVariant { primary, accent, outlined, ghost, danger }

/// Reusable TyreTrack button supporting loading state, icons, and variants.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.height = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.primary => (
          isDark ? AppColors.green500 : AppColors.navy900,
          isDark ? AppColors.navy950 : AppColors.white,
          null,
        ),
      AppButtonVariant.accent => (
          AppColors.green600,
          AppColors.white,
          null,
        ),
      AppButtonVariant.outlined => (
          Colors.transparent,
          context.colorScheme.onSurface,
          context.statusColors.cardBorder,
        ),
      AppButtonVariant.ghost => (
          Colors.transparent,
          isDark ? AppColors.green400 : AppColors.green600,
          null,
        ),
      AppButtonVariant.danger => (
          context.statusColors.critical,
          AppColors.white,
          null,
        ),
    };

    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelLarge?.copyWith(color: fg),
                ),
              ),
            ],
          );

    final button = Material(
      color: effectiveOnPressed == null
          ? (variant == AppButtonVariant.outlined ||
                  variant == AppButtonVariant.ghost
              ? Colors.transparent
              : bg.withValues(alpha: 0.45))
          : bg,
      borderRadius: AppRadius.button,
      child: InkWell(
        onTap: effectiveOnPressed,
        borderRadius: AppRadius.button,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          decoration: BoxDecoration(
            borderRadius: AppRadius.button,
            border: border != null ? Border.all(color: border) : null,
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}
