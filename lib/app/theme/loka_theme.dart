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
      secondary: Color(0xFF4C7C73),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE4F0EB),
      onSecondaryContainer: LokaColors.inkPrimaryLight,
      tertiary: LokaColors.accentWarmLight,
      onTertiary: Colors.white,
      tertiaryContainer: LokaColors.accentWarmContainerLight,
      onTertiaryContainer: LokaColors.onAccentWarmContainerLight,
      error: LokaColors.poorLight,
      onError: Colors.white,
      surface: LokaColors.surfaceLight,
      onSurface: LokaColors.inkPrimaryLight,
      surfaceContainerLowest: LokaColors.surfaceLight,
      surfaceContainerLow: LokaColors.backgroundLight,
      surfaceContainer: LokaColors.surfaceVariantLight,
      surfaceContainerHigh: Color(0xFFE3ECE6),
      surfaceContainerHighest: Color(0xFFD9E5DE),
      onSurfaceVariant: LokaColors.inkSecondaryLight,
      outline: LokaColors.outlineLight,
      outlineVariant: LokaColors.outlineVariantLight,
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
      secondary: Color(0xFF83B8AC),
      onSecondary: Color(0xFF0A2621),
      secondaryContainer: Color(0xFF1A332E),
      onSecondaryContainer: Color(0xFFD3EAE4),
      tertiary: LokaColors.accentWarmDark,
      onTertiary: Color(0xFF3E1C0E),
      tertiaryContainer: LokaColors.accentWarmContainerDark,
      onTertiaryContainer: LokaColors.onAccentWarmContainerDark,
      error: LokaColors.poorDark,
      onError: Color(0xFF2B0908),
      surface: LokaColors.surfaceDark,
      onSurface: LokaColors.inkPrimaryDark,
      surfaceContainerLowest: Color(0xFF080E0D),
      surfaceContainerLow: LokaColors.backgroundDark,
      surfaceContainer: LokaColors.surfaceDark,
      surfaceContainerHigh: LokaColors.surfaceVariantDark,
      surfaceContainerHighest: Color(0xFF243733),
      onSurfaceVariant: LokaColors.inkSecondaryDark,
      outline: LokaColors.outlineDark,
      outlineVariant: LokaColors.outlineVariantDark,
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
        letterSpacing: -0.35,
        color: colorScheme.onSurface,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LokaRadii.md),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LokaRadii.md),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LokaRadii.md),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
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
        indicatorShape: const StadiumBorder(),
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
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
