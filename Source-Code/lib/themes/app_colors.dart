import 'package:material_ui/material_ui.dart';

/// Core automotive brand palette: Dark Navy, Crisp White, and Emerald Green.
abstract final class AppColors {
  // Brand Navy
  static const Color navy950 = Color(0xFF060E1A);
  static const Color navy900 = Color(0xFF0A1628);
  static const Color navy800 = Color(0xFF0F1F38);
  static const Color navy700 = Color(0xFF162947);
  static const Color navy600 = Color(0xFF1F3557);
  static const Color navy500 = Color(0xFF2D4A73);

  // Brand Emerald Green
  static const Color green700 = Color(0xFF047857);
  static const Color green600 = Color(0xFF059669);
  static const Color green500 = Color(0xFF10B981);
  static const Color green400 = Color(0xFF34D399);
  static const Color green100 = Color(0xFFD1FAE5);
  static const Color green50 = Color(0xFFECFDF5);

  // Neutrals (Light Surfaces & Text)
  static const Color white = Color(0xFFFFFFFF);
  static const Color slate50 = Color(0xFFF4F7FA);
  static const Color slate100 = Color(0xFFEAF0F6);
  static const Color slate200 = Color(0xFFD6E0EA);
  static const Color slate300 = Color(0xFFB4C3D4);
  static const Color slate400 = Color(0xFF8396AB);
  static const Color slate500 = Color(0xFF5A6E85);
  static const Color slate600 = Color(0xFF3E5066);
  static const Color slate700 = Color(0xFF243449);

  // Semantic Status Tokens
  static const Color successLight = Color(0xFF059669);
  static const Color successDark = Color(0xFF34D399);
  static const Color warningLight = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color dangerLight = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFFF87171);
  static const Color infoLight = Color(0xFF0284C7);
  static const Color infoDark = Color(0xFF38BDF8);

  // Gradients
  static const LinearGradient heroNavyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy900, navy700],
  );

  static const LinearGradient emeraldAccentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [green600, green500],
  );
}
