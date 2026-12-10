import 'package:flutter/material.dart';

/// Typography contract from CLONE_PLAN.md §3.4.
///
/// Manrope is bundled as a variable font. Weight is applied through both
/// [TextStyle.fontWeight] (fallback synthesis) and the `wght` variation axis so
/// rendering stays faithful on platforms that support variable fonts.
abstract final class AppTypography {
  static const String fontFamily = 'Manrope';
  static const List<String> fallback = <String>[
    'Roboto',
    'Segoe UI',
    'Helvetica Neue',
    'Arial',
  ];

  static TextTheme textTheme(Color color) {
    return TextTheme(
      displayLarge: _style(
        size: 40,
        lineHeight: 48,
        weight: FontWeight.w800,
        letterSpacing: -0.8,
        color: color,
      ),
      displayMedium: _style(
        size: 32,
        lineHeight: 40,
        weight: FontWeight.w800,
        letterSpacing: -0.6,
        color: color,
      ),
      headlineLarge: _style(
        size: 28,
        lineHeight: 36,
        weight: FontWeight.w800,
        letterSpacing: -0.4,
        color: color,
      ),
      headlineMedium: _style(
        size: 24,
        lineHeight: 32,
        weight: FontWeight.w800,
        letterSpacing: -0.4,
        color: color,
      ),
      titleLarge: _style(
        size: 22,
        lineHeight: 30,
        weight: FontWeight.w700,
        letterSpacing: -0.2,
        color: color,
      ),
      titleMedium: _style(
        size: 20,
        lineHeight: 28,
        weight: FontWeight.w600,
        letterSpacing: -0.1,
        color: color,
      ),
      titleSmall: _style(
        size: 18,
        lineHeight: 26,
        weight: FontWeight.w600,
        color: color,
      ),
      bodyLarge: _style(
        size: 16,
        lineHeight: 24,
        weight: FontWeight.w500,
        color: color,
      ),
      bodyMedium: _style(
        size: 14,
        lineHeight: 20,
        weight: FontWeight.w500,
        color: color,
      ),
      bodySmall: _style(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w500,
        color: color,
      ),
      labelLarge: _style(
        size: 14,
        lineHeight: 20,
        weight: FontWeight.w600,
        color: color,
      ),
      labelMedium: _style(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w600,
        color: color,
      ),
      labelSmall: _style(
        size: 10,
        lineHeight: 14,
        weight: FontWeight.w600,
        letterSpacing: 0.8,
        color: color,
      ),
    );
  }

  /// Wordmark style reserved for splash and brand surfaces.
  static TextStyle wordmark(Color color) => _style(
    size: 44,
    lineHeight: 52,
    weight: FontWeight.w800,
    letterSpacing: -1.6,
    color: color,
  );

  static TextStyle _style({
    required double size,
    required double lineHeight,
    required FontWeight weight,
    required Color color,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fallback,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      color: color,
      fontVariations: <FontVariation>[
        FontVariation('wght', weight.value.toDouble()),
      ],
    );
  }
}
