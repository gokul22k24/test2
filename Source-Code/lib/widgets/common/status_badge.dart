import 'package:material_ui/material_ui.dart';

import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';

enum BadgeTone { optimal, caution, critical, info }

/// Pill status badge used across telemetry cards, alerts, and tyre lists.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.compact = false,
  });

  final String label;
  final BadgeTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final status = context.statusColors;
    final (fg, bg) = switch (tone) {
      BadgeTone.optimal => (status.optimal, status.optimalContainer),
      BadgeTone.caution => (status.caution, status.cautionContainer),
      BadgeTone.critical => (status.critical, status.criticalContainer),
      BadgeTone.info => (status.info, status.infoContainer),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.sm + 2,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.badge,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
