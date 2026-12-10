import 'package:flutter/material.dart';

/// The complete brand and semantic color contract for MyNotes.
///
/// Every token in CLONE_PLAN.md §3.1/§3.2/§3.3 is represented here. The class is
/// exposed to widgets through a [ThemeExtension] so light and dark values can be
/// read with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryDark,
    required this.ink,
    required this.paper,
    required this.paperAlt,
    required this.card,
    required this.surfaceAlt,
    required this.divider,
    required this.background,
    required this.surfaceLowest,
    required this.surfaceLow,
    required this.surfaceContainer,
    required this.surfaceHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textHint,
    required this.accentTint,
    required this.accentTintStrong,
    required this.error,
    required this.danger,
    required this.warning,
    required this.highlight,
    required this.gold,
    required this.success,
    required this.scrim,
    required this.overlayLight,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.darkBackground,
    required this.darkSurface,
    required this.darkSurfaceAlt,
    required this.darkDivider,
    required this.darkTextPrimary,
    required this.darkTextSecondary,
    required this.darkTextTertiary,
  });

  // ---------------------------------------------------------------------------
  // Brand palette (observed)
  // ---------------------------------------------------------------------------

  static const Color brandPrimary = Color(0xFF149EFE);
  static const Color brandPrimaryDark = Color(0xFF001C30);
  static const Color brandInk = Color(0xFF001C30);
  static const Color brandPaper = Color(0xFFFFFCF8);
  static const Color brandPaperAlt = Color(0xFFF8F6F4);
  static const Color brandCard = Color(0xFFFFFFFF);
  static const Color brandSurfaceAlt = Color(0xFFF2F2F4);
  static const Color brandDivider = Color(0xFFEDEFEF);

  /// Observed opacity ramp (percent) used for tints, borders, and disabled states.
  static const List<int> alphaRamp = <int>[
    6,
    8,
    10,
    12,
    14,
    16,
    18,
    20,
    24,
    32,
    40,
    46,
    48,
    54,
    63,
    64,
    70,
    80,
    85,
    86,
    88,
    94,
  ];

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primaryDark;
  final Color ink;
  final Color paper;
  final Color paperAlt;
  final Color card;
  final Color surfaceAlt;
  final Color divider;

  final Color background;
  final Color surfaceLowest;
  final Color surfaceLow;
  final Color surfaceContainer;
  final Color surfaceHigh;
  final Color onSurface;
  final Color onSurfaceVariant;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color textHint;

  final Color accentTint;
  final Color accentTintStrong;

  final Color error;
  final Color danger;
  final Color warning;
  final Color highlight;
  final Color gold;
  final Color success;

  final Color scrim;
  final Color overlayLight;
  final Color outline;
  final Color outlineVariant;
  final Color inverseSurface;
  final Color inverseOnSurface;

  /// Dark-mode reference tokens are kept in both themes so previews, exports,
  /// and widgets can render the alternate palette without another theme lookup.
  final Color darkBackground;
  final Color darkSurface;
  final Color darkSurfaceAlt;
  final Color darkDivider;
  final Color darkTextPrimary;
  final Color darkTextSecondary;
  final Color darkTextTertiary;

  static const AppColors light = AppColors(
    primary: brandPrimary,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD2EEFD),
    onPrimaryContainer: brandInk,
    primaryDark: brandPrimaryDark,
    ink: brandInk,
    paper: brandPaper,
    paperAlt: brandPaperAlt,
    card: brandCard,
    surfaceAlt: brandSurfaceAlt,
    divider: brandDivider,
    background: brandPaper,
    surfaceLowest: Color(0xFFFFFFFF),
    surfaceLow: Color(0xFFF8F6F4),
    surfaceContainer: Color(0xFFF2F2F4),
    surfaceHigh: Color(0xFFEDEFEF),
    onSurface: brandInk,
    onSurfaceVariant: Color(0xB3001C30),
    textPrimary: Color(0xFF001C30),
    textSecondary: Color(0xB3001C30),
    textTertiary: Color(0x8A001C30),
    textDisabled: Color(0x66001C30),
    textHint: Color(0x3D001C30),
    accentTint: Color(0x1462A2F8),
    accentTintStrong: Color(0x1F149EFE),
    error: Color(0xFFFF6B41),
    danger: Color(0xFFFF5756),
    warning: Color(0xFFE45F00),
    highlight: Color(0xFFFDD35A),
    gold: Color(0xFFBF8143),
    success: Color(0xFF1F9D4D),
    scrim: Color(0x8A000000),
    overlayLight: Color(0x33FFFFFF),
    outline: Color(0xFFDCE0E8),
    outlineVariant: Color(0xFFEDEFEF),
    inverseSurface: Color(0xFF001C30),
    inverseOnSurface: Color(0xFFFFFCF8),
    darkBackground: Color(0xFF121214),
    darkSurface: Color(0xFF1F1F21),
    darkSurfaceAlt: Color(0xFF27272A),
    darkDivider: Color(0x33FFFFFF),
    darkTextPrimary: Color(0xFFFFFFFF),
    darkTextSecondary: Color(0xB3FFFFFF),
    darkTextTertiary: Color(0x8AFFFFFF),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFF4AA6FF),
    onPrimary: brandInk,
    primaryContainer: Color(0xFF003A5C),
    onPrimaryContainer: Color(0xFFD2EEFD),
    primaryDark: brandPrimaryDark,
    ink: brandInk,
    paper: brandPaper,
    paperAlt: brandPaperAlt,
    card: Color(0xFF1F1F21),
    surfaceAlt: Color(0xFF27272A),
    divider: Color(0x33FFFFFF),
    background: Color(0xFF121214),
    surfaceLowest: Color(0xFF0D0D0F),
    surfaceLow: Color(0xFF1F1F21),
    surfaceContainer: Color(0xFF27272A),
    surfaceHigh: Color(0xFF303034),
    onSurface: Color(0xFFFFFFFF),
    onSurfaceVariant: Color(0xB3FFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xB3FFFFFF),
    textTertiary: Color(0x8AFFFFFF),
    textDisabled: Color(0x66FFFFFF),
    textHint: Color(0x3DFFFFFF),
    accentTint: Color(0x144AA6FF),
    accentTintStrong: Color(0x1F4AA6FF),
    error: Color(0xFFFF8A68),
    danger: Color(0xFFFF5756),
    warning: Color(0xFFFFA45C),
    highlight: Color(0xFFFDD35A),
    gold: Color(0xFFD9A66B),
    success: Color(0xFF36D057),
    scrim: Color(0x8A000000),
    overlayLight: Color(0x33FFFFFF),
    outline: Color(0xFF3D3D42),
    outlineVariant: Color(0xFF2C2C31),
    inverseSurface: Color(0xFFFFFFFF),
    inverseOnSurface: Color(0xFF121214),
    darkBackground: Color(0xFF121214),
    darkSurface: Color(0xFF1F1F21),
    darkSurfaceAlt: Color(0xFF27272A),
    darkDivider: Color(0x33FFFFFF),
    darkTextPrimary: Color(0xFFFFFFFF),
    darkTextSecondary: Color(0xB3FFFFFF),
    darkTextTertiary: Color(0x8AFFFFFF),
  );

  @override
  AppColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? primaryDark,
    Color? ink,
    Color? paper,
    Color? paperAlt,
    Color? card,
    Color? surfaceAlt,
    Color? divider,
    Color? background,
    Color? surfaceLowest,
    Color? surfaceLow,
    Color? surfaceContainer,
    Color? surfaceHigh,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDisabled,
    Color? textHint,
    Color? accentTint,
    Color? accentTintStrong,
    Color? error,
    Color? danger,
    Color? warning,
    Color? highlight,
    Color? gold,
    Color? success,
    Color? scrim,
    Color? overlayLight,
    Color? outline,
    Color? outlineVariant,
    Color? inverseSurface,
    Color? inverseOnSurface,
    Color? darkBackground,
    Color? darkSurface,
    Color? darkSurfaceAlt,
    Color? darkDivider,
    Color? darkTextPrimary,
    Color? darkTextSecondary,
    Color? darkTextTertiary,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      primaryDark: primaryDark ?? this.primaryDark,
      ink: ink ?? this.ink,
      paper: paper ?? this.paper,
      paperAlt: paperAlt ?? this.paperAlt,
      card: card ?? this.card,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      divider: divider ?? this.divider,
      background: background ?? this.background,
      surfaceLowest: surfaceLowest ?? this.surfaceLowest,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDisabled: textDisabled ?? this.textDisabled,
      textHint: textHint ?? this.textHint,
      accentTint: accentTint ?? this.accentTint,
      accentTintStrong: accentTintStrong ?? this.accentTintStrong,
      error: error ?? this.error,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      highlight: highlight ?? this.highlight,
      gold: gold ?? this.gold,
      success: success ?? this.success,
      scrim: scrim ?? this.scrim,
      overlayLight: overlayLight ?? this.overlayLight,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      inverseOnSurface: inverseOnSurface ?? this.inverseOnSurface,
      darkBackground: darkBackground ?? this.darkBackground,
      darkSurface: darkSurface ?? this.darkSurface,
      darkSurfaceAlt: darkSurfaceAlt ?? this.darkSurfaceAlt,
      darkDivider: darkDivider ?? this.darkDivider,
      darkTextPrimary: darkTextPrimary ?? this.darkTextPrimary,
      darkTextSecondary: darkTextSecondary ?? this.darkTextSecondary,
      darkTextTertiary: darkTextTertiary ?? this.darkTextTertiary,
    );
  }

  /// Theme changes are an intentional hard swap (no wallpaper-derived colors),
  /// so interpolation between the two token sets is not required.
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return t < 0.5 ? this : other;
  }

  /// Convenience list of the observed brand colors for QA surfaces.
  static List<({String name, Color color})> get brandSamples =>
      <({String name, Color color})>[
        (name: 'signal', color: brandPrimary),
        (name: 'ink', color: brandPrimaryDark),
        (name: 'paper', color: brandPaper),
        (name: 'paper alt', color: brandPaperAlt),
        (name: 'card', color: brandCard),
        (name: 'surface alt', color: brandSurfaceAlt),
        (name: 'divider', color: brandDivider),
        (name: 'error', color: light.error),
        (name: 'danger', color: light.danger),
        (name: 'warning', color: light.warning),
        (name: 'gold', color: light.gold),
        (name: 'success', color: light.success),
      ];
}

extension AppColorsContext on BuildContext {
  /// Reads the MyNotes token extension from the active theme.
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
