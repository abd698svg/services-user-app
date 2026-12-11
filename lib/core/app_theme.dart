import 'package:flutter/material.dart';

export 'theme/app_colors.dart';
export 'theme/app_decorations.dart';

import 'theme/app_colors.dart';
import 'theme/app_decorations.dart';

// Brand and semantic colour tokens are exported from app_colors.dart.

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
    );

    final primaryButtonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.taupe.withValues(alpha: 0.3);
        }
        return AppColors.primary;
      }),
      foregroundColor: const WidgetStatePropertyAll(AppColors.surface),
      minimumSize: const WidgetStatePropertyAll(Size(0, 56)),
      shape: WidgetStatePropertyAll(buttonShape),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: const WidgetStatePropertyAll(labelLarge),
      overlayColor: WidgetStatePropertyAll(
        AppColors.primaryDark.withValues(alpha: 0.2),
      ),
    );

    final inputBorder = const BorderSide(color: AppColors.border, width: 1);

    // Component themes.
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.surface,
        secondary: AppColors.primaryDark,
        onSecondary: AppColors.surface,
        error: AppColors.error,
        onError: AppColors.surface,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        outline: AppColors.border,
        outlineVariant: AppColors.border,
      ),
      textTheme: textTheme,

      // App bar theme.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 2,
        shadowColor: AppColors.shadow,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: 20,
          height: 1.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),

      // Button themes.
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          foregroundColor: const WidgetStatePropertyAll(AppColors.primary),
          minimumSize: const WidgetStatePropertyAll(Size(0, 56)),
          shape: WidgetStatePropertyAll(buttonShape),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.primary, width: 1),
          ),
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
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
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.border, width: 1),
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
        contentTextStyle: bodyMedium.copyWith(color: AppColors.surface),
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
          borderSide: BorderSide(color: AppColors.primary, width: 1),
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
