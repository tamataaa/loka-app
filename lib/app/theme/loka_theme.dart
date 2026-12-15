import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'loka_tokens.dart';

class LokaTheme {
  const LokaTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: LokaColors.primaryLight,
      onPrimary: LokaColors.onPrimaryLight,
      primaryContainer: LokaColors.primaryContainerLight,
      onPrimaryContainer: LokaColors.onPrimaryContainerLight,
      secondary: Color(0xFF334E68),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE2EBF3),
      onSecondaryContainer: Color(0xFF102A43),
      tertiary: Color(0xFF1D6F8A),
      onTertiary: Colors.white,
      error: LokaColors.poorLight,
      onError: Colors.white,
      surface: LokaColors.surfaceLight,
      onSurface: LokaColors.inkPrimaryLight,
      surfaceContainerLowest: LokaColors.surfaceLight,
      surfaceContainerLow: LokaColors.backgroundLight,
      surfaceContainer: LokaColors.surfaceVariantLight,
      surfaceContainerHigh: Color(0xFFE6ECF2),
      surfaceContainerHighest: Color(0xFFDDE5EE),
      onSurfaceVariant: LokaColors.inkSecondaryLight,
      outline: LokaColors.outlineLight,
      outlineVariant: Color(0xFFE5ECF2),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: LokaColors.backgroundLight,
      semanticColors: LokaSemanticColors.light,
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: LokaColors.primaryDark,
      onPrimary: LokaColors.onPrimaryDark,
      primaryContainer: LokaColors.primaryContainerDark,
      onPrimaryContainer: LokaColors.onPrimaryContainerDark,
      secondary: Color(0xFF8FB3D4),
      onSecondary: Color(0xFF0C2236),
      secondaryContainer: Color(0xFF1D344A),
      onSecondaryContainer: Color(0xFFD4E5F5),
      tertiary: Color(0xFF66C7E2),
      onTertiary: Color(0xFF062936),
      error: LokaColors.poorDark,
      onError: Color(0xFF2B0908),
      surface: LokaColors.surfaceDark,
      onSurface: LokaColors.inkPrimaryDark,
      surfaceContainerLowest: Color(0xFF0A0F14),
      surfaceContainerLow: LokaColors.backgroundDark,
      surfaceContainer: LokaColors.surfaceDark,
      surfaceContainerHigh: LokaColors.surfaceVariantDark,
      surfaceContainerHighest: Color(0xFF283645),
      onSurfaceVariant: LokaColors.inkSecondaryDark,
      outline: LokaColors.outlineDark,
      outlineVariant: Color(0xFF23303D),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: LokaColors.backgroundDark,
      semanticColors: LokaSemanticColors.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required LokaSemanticColors semanticColors,
  }) {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      colorScheme.brightness == Brightness.dark
          ? ThemeData.dark().textTheme
          : ThemeData.light().textTheme,
    );

    final textTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: colorScheme.onSurface,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colorScheme.onSurface,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
        height: 1.45,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
        height: 1.4,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      extensions: [semanticColors],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LokaRadii.lg),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LokaRadii.pill),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LokaRadii.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LokaRadii.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LokaRadii.sheet),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
