import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppRadius {
  static const double xs = 2;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double navBar = 32;
  static const double pill = 999;

  // Compatibility aliases used by existing widgets.
  static const double input = sm;
  static const double button = md;
  static const double card = lg;
  static const double dialog = xl;
  static const double sheet = 28;
}

class AppDecorations {
  static const LinearGradient primaryGradient = AppColors.primaryGradient;

  static const BoxShadow softShadow = BoxShadow(
    color: AppColors.shadow,
    blurRadius: 24,
    offset: Offset(0, 8),
  );

  static const BoxShadow primaryShadow = BoxShadow(
    color: Color(0x4DF97316),
    blurRadius: 16,
    offset: Offset(0, 6),
  );
}

class AppBorders {
  static const BorderSide outline = BorderSide(
    color: AppColors.border,
    width: 1,
  );

  static const BorderSide hairline = BorderSide(
    color: AppColors.border,
    width: 1,
  );
}
