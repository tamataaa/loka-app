import 'package:flutter/material.dart';

/// Semantic design tokens for Loka.
///
/// Strategy: Restrained Product UI built around Signal Teal with crisp
/// neutral light/dark surfaces and high-legibility telemetry status roles.
class LokaColors {
  const LokaColors._();

  // Brand Primary — Signal Teal (distinctive against OSM/Carto map tiles)
  static const Color primaryLight = Color(0xFF0D7A6F);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color primaryContainerLight = Color(0xFFD3F2ED);
  static const Color onPrimaryContainerLight = Color(0xFF053832);

  static const Color primaryDark = Color(0xFF39C6B5);
  static const Color onPrimaryDark = Color(0xFF042A26);
  static const Color primaryContainerDark = Color(0xFF0C4D46);
  static const Color onPrimaryContainerDark = Color(0xFFCFF4EF);

  // Neutral Surfaces — Light (cool-neutral, never coffee-cream)
  static const Color backgroundLight = Color(0xFFF6F8FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFEEF2F6);
  static const Color outlineLight = Color(0xFFD6DEE6);
  static const Color inkPrimaryLight = Color(0xFF101820);
  static const Color inkSecondaryLight = Color(0xFF475569);

  // Neutral Surfaces — Dark (first-class late-night WFC mode)
  static const Color backgroundDark = Color(0xFF0D1217);
  static const Color surfaceDark = Color(0xFF151D25);
  static const Color surfaceVariantDark = Color(0xFF1F2A35);
  static const Color outlineDark = Color(0xFF2D3B49);
  static const Color inkPrimaryDark = Color(0xFFF1F5F9);
  static const Color inkSecondaryDark = Color(0xFF9FB0C3);

  // Telemetry Status Palette (strictly for WFC objective metrics)
  static const Color goodLight = Color(0xFF0F8A5F);
  static const Color goodBgLight = Color(0xFFE3F7EE);
  static const Color goodDark = Color(0xFF3FD49A);
  static const Color goodBgDark = Color(0xFF0E3326);

  static const Color moderateLight = Color(0xFFB86B0A);
  static const Color moderateBgLight = Color(0xFFFEF3DE);
  static const Color moderateDark = Color(0xFFF4B24E);
  static const Color moderateBgDark = Color(0xFF3A2910);

  static const Color poorLight = Color(0xFFC43B38);
  static const Color poorBgLight = Color(0xFFFDE8E8);
  static const Color poorDark = Color(0xFFF47B77);
  static const Color poorBgDark = Color(0xFF3B1817);
}

class LokaRadii {
  const LokaRadii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 14;
  static const double sheet = 20;
  static const double pill = 999;
}

class LokaSpacing {
  const LokaSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

/// ThemeExtension exposing WFC telemetry semantic colors cleanly in both
/// Light and Dark themes.
@immutable
class LokaSemanticColors extends ThemeExtension<LokaSemanticColors> {
  const LokaSemanticColors({
    required this.good,
    required this.goodContainer,
    required this.moderate,
    required this.moderateContainer,
    required this.poor,
    required this.poorContainer,
    required this.subtleText,
    required this.hairline,
  });

  final Color good;
  final Color goodContainer;
  final Color moderate;
  final Color moderateContainer;
  final Color poor;
  final Color poorContainer;
  final Color subtleText;
  final Color hairline;

  static const light = LokaSemanticColors(
    good: LokaColors.goodLight,
    goodContainer: LokaColors.goodBgLight,
    moderate: LokaColors.moderateLight,
    moderateContainer: LokaColors.moderateBgLight,
    poor: LokaColors.poorLight,
    poorContainer: LokaColors.poorBgLight,
    subtleText: LokaColors.inkSecondaryLight,
    hairline: LokaColors.outlineLight,
  );

  static const dark = LokaSemanticColors(
    good: LokaColors.goodDark,
    goodContainer: LokaColors.goodBgDark,
    moderate: LokaColors.moderateDark,
    moderateContainer: LokaColors.moderateBgDark,
    poor: LokaColors.poorDark,
    poorContainer: LokaColors.poorBgDark,
    subtleText: LokaColors.inkSecondaryDark,
    hairline: LokaColors.outlineDark,
  );

  @override
  LokaSemanticColors copyWith({
    Color? good,
    Color? goodContainer,
    Color? moderate,
    Color? moderateContainer,
    Color? poor,
    Color? poorContainer,
    Color? subtleText,
    Color? hairline,
  }) {
    return LokaSemanticColors(
      good: good ?? this.good,
      goodContainer: goodContainer ?? this.goodContainer,
      moderate: moderate ?? this.moderate,
      moderateContainer: moderateContainer ?? this.moderateContainer,
      poor: poor ?? this.poor,
      poorContainer: poorContainer ?? this.poorContainer,
      subtleText: subtleText ?? this.subtleText,
      hairline: hairline ?? this.hairline,
    );
  }

  @override
  LokaSemanticColors lerp(ThemeExtension<LokaSemanticColors>? other, double t) {
    if (other is! LokaSemanticColors) return this;
    return LokaSemanticColors(
      good: Color.lerp(good, other.good, t)!,
      goodContainer: Color.lerp(goodContainer, other.goodContainer, t)!,
      moderate: Color.lerp(moderate, other.moderate, t)!,
      moderateContainer: Color.lerp(
        moderateContainer,
        other.moderateContainer,
        t,
      )!,
      poor: Color.lerp(poor, other.poor, t)!,
      poorContainer: Color.lerp(poorContainer, other.poorContainer, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
    );
  }
}

extension LokaThemeContextX on BuildContext {
  LokaSemanticColors get lokaColors =>
      Theme.of(this).extension<LokaSemanticColors>() ??
      LokaSemanticColors.light;
}
