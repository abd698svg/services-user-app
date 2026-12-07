import 'package:flutter/material.dart';

// Brand and semantic colour tokens.
class AppColors {
  static const Color primary = Color(0xFFF97316);
  static const Color primaryDark = Color(0xFFE8590C);
  static const Color primarySoft = Color(0xFFFFEDD5);
  static const Color ink = Color(0xFF1E293B);
  static const Color inkMuted = Color(0xFF57534E);
  static const Color taupe = Color(0xFFA8998A);
  static const Color background = Color(0xFFF5F3EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color onPrimary = ink;

  // Status colours copied from the existing screen badge implementations.
  static const Color statusNew = Color(0xFFC2410C);
  static const Color statusInProgress = Color(0xFFF26B0F);
  static const Color statusResolved = Color(0xFF166534);
  static const Color statusClosed = Color(0xFF57534E);
  static const Color statusUnknown = Color(0xFF78716C);

  // Priority colours copied from the existing priority chips.
  static const Color priorityHigh = Color(0xFFFED7AA);
  static const Color priorityMedium = Color(0xFFFFEDD5);
  static const Color priorityLow = Color(0xFFC2410C);
}

// Shared corner radius tokens.
class AppRadius {
  static const double input = 14;
  static const double button = 16;
  static const double card = 20;
  static const double dialog = 24;
  static const double sheet = 28;
  static const double pill = 999;
}

// Shared border tokens.
class AppBorders {
  static const BorderSide outline = BorderSide(
    color: AppColors.ink,
    width: 1.5,
  );
  static const BorderSide hairline = BorderSide(
    color: Color(0x66A8998A),
    width: 1,
  );
}

class AppTheme {
  static const String fontFamily = 'IBM Plex Sans Arabic';

  static ThemeData light() {
    // Typography with the Arabic-safe fixed spacing and heights.
    const headlineLarge = TextStyle(
      fontSize: 28,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    const headlineMedium = TextStyle(
      fontSize: 24,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    const titleLarge = TextStyle(
      fontSize: 20,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    const titleMedium = TextStyle(
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    );
    const bodyLarge = TextStyle(
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
    );
    const bodyMedium = TextStyle(
      fontSize: 14,
      height: 1.5,
      fontWeight: FontWeight.w400,
      color: AppColors.inkMuted,
    );
    const bodySmall = TextStyle(
      fontSize: 12,
      height: 1.5,
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
    );
    const labelLarge = TextStyle(
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: AppColors.onPrimary,
    );
    const labelMedium = TextStyle(
      fontSize: 12,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    );

    final textTheme = const TextTheme(
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
    ).apply(fontFamily: fontFamily);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
      side: AppBorders.outline,
    );

    final primaryButtonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.taupe.withValues(alpha: 0.3);
        }
        return AppColors.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.taupe;
        }
        return AppColors.onPrimary;
      }),
      minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
      shape: WidgetStatePropertyAll(buttonShape),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: const WidgetStatePropertyAll(labelLarge),
      overlayColor: WidgetStatePropertyAll(
        AppColors.primaryDark.withValues(alpha: 0.2),
      ),
    );

    final inputBorder = BorderSide(
      color: AppColors.ink.withValues(alpha: 0.35),
      width: 1.5,
    );

    // Component themes.
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.ink,
        onSecondary: AppColors.surface,
        error: AppColors.error,
        onError: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        outline: AppColors.ink,
      ),
      textTheme: textTheme,

      // App bar theme.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: titleLarge,
        shape: Border(bottom: AppBorders.hairline),
        iconTheme: const IconThemeData(color: AppColors.ink),
      ),

      // Button themes.
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
          minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
          shape: WidgetStatePropertyAll(buttonShape),
          side: const WidgetStatePropertyAll(AppBorders.outline),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: const WidgetStatePropertyAll(labelLarge),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(AppColors.primaryDark),
          textStyle: const WidgetStatePropertyAll(labelLarge),
        ),
      ),

      // Form field theme.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: inputBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: inputBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        hintStyle: const TextStyle(color: AppColors.taupe),
        labelStyle: const TextStyle(color: AppColors.inkMuted),
        errorStyle: const TextStyle(fontSize: 12, color: AppColors.error),
        prefixIconColor: AppColors.taupe,
      ),

      // Surface and feedback themes.
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: AppBorders.outline,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.primarySoft,
        side: AppBorders.hairline,
        shape: StadiumBorder(side: AppBorders.hairline),
        labelStyle: labelMedium,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
          side: AppBorders.outline,
        ),
        titleTextStyle: titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: AppBorders.outline,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: bodyMedium.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
      ),

      // Navigation themes.
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.taupe,
        selectedIconTheme: const IconThemeData(color: AppColors.ink),
        selectedLabelStyle: labelMedium.copyWith(color: AppColors.ink),
        unselectedLabelStyle: labelMedium.copyWith(color: AppColors.taupe),
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        elevation: 0,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.ink
                : AppColors.taupe,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.ink
                : AppColors.taupe,
          );
        }),
      ),

      // Selection, progress, and divider themes.
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.primary
              : Colors.transparent;
        }),
      ),
      radioTheme: const RadioThemeData(
        fillColor: WidgetStatePropertyAll(AppColors.primary),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.primary),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.taupe.withValues(alpha: 0.35);
        }),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.taupe.withValues(alpha: 0.4),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.ink,
        textColor: AppColors.ink,
      ),

      // Tab theme.
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.ink,
        unselectedLabelColor: AppColors.taupe,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.primary, width: 3),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: labelMedium,
        unselectedLabelStyle: labelMedium,
        splashFactory: NoSplash.splashFactory,
      ),
    );
  }
}
