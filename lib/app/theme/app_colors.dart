import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color deepPurple = Color(0xFF24005C);
  static const Color primary = Color(0xFF6416D9);
  static const Color primaryLight = Color(0xFF842BFA);
  static const Color primaryDark = Color(0xFF24005C);
  static const Color accent = Color(0xFF842BFA);
  static const Color lavenderSurface = Color(0xFFF0E9FF);

  static const Color background = Color(0xFFF7F6FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF3F0FA);

  static const Color textPrimary = Color(0xFF17152A);
  static const Color textSecondary = Color(0xFF77758A);
  static const Color textTertiary = Color(0xFF9CA3AF);

  static const Color success = Color(0xFF15966A);
  static const Color successLight = Color(0xFFE6F7EE);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF5E7);
  static const Color error = Color(0xFFE5485D);
  static const Color errorLight = Color(0xFFFDECEC);

  static const Color border = Color(0xFFEAE7F2);
  static const Color divider = Color(0xFFF0EDF7);

  static const Color shimmerBase = Color(0xFFE8ECF4);
  static const Color shimmerHighlight = Color(0xFFF5F7FB);

  static const Color shadow = Color(0x0D17152A);

  static const LinearGradient categoryActiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF842BFA),
      Color(0xFFD946EF),
      Color(0xFFF59E0B),
    ],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF842BFA),
      Color(0xFF6416D9),
    ],
  );
}
