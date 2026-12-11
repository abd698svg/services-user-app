import 'package:flutter/material.dart';

/// Central application colour tokens.
class AppColors {
  static const Color primary = Color(0xFFF97316);
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFB923C), primary],
  );
  static const Color primaryDark = Color(0xFFEA580C);
  static const Color primaryLight = Color(0xFFFFEDD5);
  static const Color primaryMid = Color(0xFFFDBA74);
  static const Color primarySoft = Color(0xFFFFF7ED);

  static const Color background = Color(0xFFF5F3EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFF1E7DD);
  static const Color shadow = Color(0x14000000);

  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF57534E);

  // Compatibility aliases used by existing widgets.
  static const Color ink = textPrimary;
  static const Color inkMuted = textSecondary;
  static const Color taupe = Color(0xFFA8998A);
  static const Color error = Color(0xFFDC2626);
  static const Color errorBackground = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFCA5A5);
  static const Color errorText = Color(0xFF991B1B);
  static const Color success = Color(0xFF16A34A);
  static const Color successBackground = Color(0xFFF0FDF4);
  static const Color disabledSurface = Color(0xFFF5F0EA);
  static const Color scrim = Color(0x731F2937);
  static const Color onPrimary = Colors.white;

  static const Color statusNew = Color(0xFFC2410C);
  static const Color statusInProgress = Color(0xFFF26B0F);
  static const Color statusResolved = Color(0xFF166534);
  static const Color statusClosed = Color(0xFF57534E);
  static const Color statusUnknown = textSecondary;

  static const Color priorityHigh = Color(0xFFFED7AA);
  static const Color priorityMedium = primaryLight;
  static const Color priorityLow = Color(0xFFC2410C);
}
