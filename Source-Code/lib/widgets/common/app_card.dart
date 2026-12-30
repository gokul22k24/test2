import 'package:material_ui/material_ui.dart';

import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/app_theme.dart';
import '../../themes/theme_extensions.dart';

/// Rounded card with hairline border and subtle ambient shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.onTap,
    this.borderColor,
    this.backgroundColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? backgroundColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final bg = backgroundColor ?? context.colorScheme.surface;

    final decoration = BoxDecoration(
      color: bg,
      borderRadius: AppRadius.card,
      border: Border.all(color: borderColor ?? status.cardBorder),
      boxShadow: elevated
          ? [
              BoxShadow(
                color: status.cardShadow,
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.card,
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    return Container(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.card,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.card,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Signature dark navy hero surface with subtle emerald highlight accent.
class AppHeroCard extends StatelessWidget {
  const AppHeroCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPaddingLarge,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroNavyGradient,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.navy600),
        boxShadow: const [
          BoxShadow(
            color: Color(0x280A1628),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.card,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.card,
          child: Theme(
            data: AppTheme.darkTheme,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
