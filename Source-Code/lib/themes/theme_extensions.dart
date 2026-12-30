import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Semantic automotive telemetry colors attached to ThemeData.
@immutable
class TyreStatusColors extends ThemeExtension<TyreStatusColors> {
  const TyreStatusColors({
    required this.optimal,
    required this.optimalContainer,
    required this.caution,
    required this.cautionContainer,
    required this.critical,
    required this.criticalContainer,
    required this.info,
    required this.infoContainer,
    required this.cardBorder,
    required this.cardShadow,
  });

  final Color optimal;
  final Color optimalContainer;
  final Color caution;
  final Color cautionContainer;
  final Color critical;
  final Color criticalContainer;
  final Color info;
  final Color infoContainer;
  final Color cardBorder;
  final Color cardShadow;

  static const TyreStatusColors light = TyreStatusColors(
    optimal: AppColors.successLight,
    optimalContainer: Color(0xFFD1FAE5),
    caution: AppColors.warningLight,
    cautionContainer: Color(0xFFFEF3C7),
    critical: AppColors.dangerLight,
    criticalContainer: Color(0xFFFEE2E2),
    info: AppColors.infoLight,
    infoContainer: Color(0xFFE0F2FE),
    cardBorder: AppColors.slate200,
    cardShadow: Color(0x140A1628),
  );

  static const TyreStatusColors dark = TyreStatusColors(
    optimal: AppColors.successDark,
    optimalContainer: Color(0xFF064E3B),
    caution: AppColors.warningDark,
    cautionContainer: Color(0xFF451A03),
    critical: AppColors.dangerDark,
    criticalContainer: Color(0xFF450A0A),
    info: AppColors.infoDark,
    infoContainer: Color(0xFF082F49),
    cardBorder: AppColors.navy600,
    cardShadow: Color(0x40000000),
  );

  @override
  TyreStatusColors copyWith({
    Color? optimal,
    Color? optimalContainer,
    Color? caution,
    Color? cautionContainer,
    Color? critical,
    Color? criticalContainer,
    Color? info,
    Color? infoContainer,
    Color? cardBorder,
    Color? cardShadow,
  }) {
    return TyreStatusColors(
      optimal: optimal ?? this.optimal,
      optimalContainer: optimalContainer ?? this.optimalContainer,
      caution: caution ?? this.caution,
      cautionContainer: cautionContainer ?? this.cautionContainer,
      critical: critical ?? this.critical,
      criticalContainer: criticalContainer ?? this.criticalContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      cardBorder: cardBorder ?? this.cardBorder,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  TyreStatusColors lerp(ThemeExtension<TyreStatusColors>? other, double t) {
    if (other is! TyreStatusColors) return this;
    return TyreStatusColors(
      optimal: Color.lerp(optimal, other.optimal, t)!,
      optimalContainer: Color.lerp(optimalContainer, other.optimalContainer, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      cautionContainer: Color.lerp(cautionContainer, other.cautionContainer, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      criticalContainer:
          Color.lerp(criticalContainer, other.criticalContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension ThemeContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  TyreStatusColors get statusColors =>
      Theme.of(this).extension<TyreStatusColors>() ?? TyreStatusColors.light;
}
