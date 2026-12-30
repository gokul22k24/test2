import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../services/responsive.dart';
import '../../themes/app_spacing.dart';

/// Centers page content with adaptive padding across Android screen sizes.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppConstants.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? Responsive.screenPadding(context),
          child: child,
        ),
      ),
    );
  }
}

/// Arranges children in equal-width columns that adapt to screen breakpoints.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.columns,
    this.spacing = AppSpacing.md,
    this.runSpacing = AppSpacing.md,
  });

  final List<Widget> children;
  final int? columns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final effectiveColumns = columns ?? Responsive.gridColumns(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalSpacing = spacing * (effectiveColumns - 1);
        final itemWidth =
            ((constraints.maxWidth - totalSpacing) / effectiveColumns)
                .clamp(0.0, double.infinity);

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
