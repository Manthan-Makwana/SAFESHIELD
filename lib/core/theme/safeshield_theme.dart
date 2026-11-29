import 'package:flutter/material.dart';
import 'package:safeshield/core/constants/app_colors.dart';

abstract final class SafeShieldTheme {
  static const String fontFamily = 'sans-serif';

  static ThemeData light({bool reduceMotion = false}) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.electricBlue,
        onPrimary: AppColors.pureWhite,
        primaryContainer: AppColors.electricBlueSoft,
        onPrimaryContainer: AppColors.deepNavy,
        secondary: AppColors.emeraldGreen,
        onSecondary: AppColors.pureWhite,
        secondaryContainer: AppColors.emeraldSoft,
        onSecondaryContainer: AppColors.emeraldDarkSurface,
        error: AppColors.warningRed,
        onError: AppColors.pureWhite,
        errorContainer: AppColors.warningRedSoft,
        onErrorContainer: Color(0xFF7F1D1D),
        surface: AppColors.softWhite,
        onSurface: AppColors.deepNavy,
        surfaceContainerLowest: AppColors.pureWhite,
        surfaceContainerLow: AppColors.softWhite,
        surfaceContainer: AppColors.lightMutedSurface,
        surfaceContainerHigh: Color(0xFFE2E8F0),
        onSurfaceVariant: AppColors.slateGrey,
        outline: AppColors.lightBorder,
        outlineVariant: Color(0xFFCBD5E1),
      ),
      scaffoldBackgroundColor: AppColors.softWhite,
      fontFamily: fontFamily,
    );

    return _applySharedStyling(base, isDark: false, reduceMotion: reduceMotion);
  }

  static ThemeData dark({bool reduceMotion = false}) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.electricBlueBright,
        onPrimary: AppColors.pureWhite,
        primaryContainer: Color(0xFF1E3A8A),
        onPrimaryContainer: AppColors.electricBlueSoft,
        secondary: AppColors.emeraldGreen,
        onSecondary: AppColors.deepNavy,
        secondaryContainer: AppColors.emeraldDarkSurface,
        onSecondaryContainer: AppColors.emeraldSoft,
        error: AppColors.warningRed,
        onError: AppColors.pureWhite,
        errorContainer: Color(0xFF7F1D1D),
        onErrorContainer: AppColors.warningRedSoft,
        surface: AppColors.deepNavy,
        onSurface: AppColors.softWhite,
        surfaceContainerLowest: Color(0xFF070C17),
        surfaceContainerLow: AppColors.navySurface,
        surfaceContainer: AppColors.navyCard,
        surfaceContainerHigh: Color(0xFF1E2B4A),
        onSurfaceVariant: AppColors.slateLight,
        outline: AppColors.navyBorder,
        outlineVariant: Color(0xFF1E293B),
      ),
      scaffoldBackgroundColor: AppColors.deepNavy,
      fontFamily: fontFamily,
    );

    return _applySharedStyling(base, isDark: true, reduceMotion: reduceMotion);
  }

  static ThemeData _applySharedStyling(
    ThemeData base, {
    required bool isDark,
    required bool reduceMotion,
  }) {
    final cs = base.colorScheme;
    final textTheme = base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: cs.onSurface,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: cs.onSurface,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: cs.onSurface,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.45,
        color: cs.onSurface,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        fontSize: 13.5,
        height: 1.42,
        color: cs.onSurfaceVariant,
      ),
      labelMedium: base.textTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      pageTransitionsTheme: reduceMotion
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
              },
            )
          : const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
              },
            ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: cs.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isDark ? AppColors.navySurface : AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: cs.outline, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.navySurface : AppColors.pureWhite,
        elevation: 0,
        height: 70,
        indicatorColor: cs.primary.withValues(alpha: isDark ? 0.22 : 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? cs.primary : cs.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? cs.primary : cs.onSurfaceVariant,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.pureWhite;
          }
          return isDark ? AppColors.slateLight : AppColors.slateGrey;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.emeraldGreen;
          }
          return isDark ? AppColors.navyCard : AppColors.lightBorder;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.navyCard : AppColors.lightMutedSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: cs.outline),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: cs.outline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
