import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds the fixed light and dark themes for MyNotes.
///
/// No wallpaper-derived / dynamic colors are used: the brand palette is fixed
/// and shared by every surface.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final AppColors colors = isDark ? AppColors.dark : AppColors.light;
    final ColorScheme scheme = isDark
        ? _darkScheme(colors)
        : _lightScheme(colors);
    final TextTheme textTheme = AppTypography.textTheme(colors.textPrimary);

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fallback,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[colors],
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colors.textPrimary,
        ),
        iconTheme: IconThemeData(color: colors.textPrimary, size: 24),
        actionsIconTheme: IconThemeData(color: colors.textPrimary, size: 24),
      ),
      cardTheme: CardThemeData(
        color: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.dialogMargin,
          vertical: AppSpacing.xxl,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colors.textPrimary,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceLowest,
        modalBackgroundColor: colors.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        showDragHandle: false,
        constraints: const BoxConstraints(maxWidth: 640),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          side: BorderSide(color: colors.outline),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
          foregroundColor: colors.primary,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
        highlightElevation: 5,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        extendedTextStyle: textTheme.labelLarge?.copyWith(
          color: colors.onPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainer,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textTertiary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceContainer,
        selectedColor: colors.accentTintStrong,
        disabledColor: colors.surfaceContainer,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: colors.textSecondary,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colors.primary,
        ),
        checkmarkColor: colors.primary,
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.inverseOnSurface,
        ),
        actionTextColor: colors.primary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: colors.surfaceLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colors.accentTintStrong,
        indicatorShape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        labelTextStyle: WidgetStatePropertyAll<TextStyle?>(
          textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
        ),
        iconTheme: WidgetStatePropertyAll<IconThemeData?>(
          IconThemeData(color: colors.textSecondary, size: 22),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.textSecondary,
        textColor: colors.textPrimary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        minVerticalPadding: AppSpacing.sm,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      iconTheme: IconThemeData(color: colors.textSecondary, size: 24),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainer,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.accentTintStrong,
        selectionHandleColor: colors.primary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: AppRadius.smAll,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colors.inverseOnSurface,
        ),
        waitDuration: const Duration(milliseconds: 500),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return colors.primary;
            }
            return colors.surfaceContainer;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return colors.onPrimary;
            }
            return colors.textSecondary;
          }),
          textStyle: WidgetStatePropertyAll<TextStyle?>(textTheme.labelMedium),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: colors.outlineVariant),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          ),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll<Color>(colors.textSecondary),
          overlayColor: WidgetStatePropertyAll<Color>(colors.accentTint),
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size.square(AppSpacing.minTouchTarget),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        ),
      ),
    );
  }

  static ColorScheme _lightScheme(AppColors c) => ColorScheme(
    brightness: Brightness.light,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primaryContainer,
    onPrimaryContainer: c.onPrimaryContainer,
    secondary: c.ink,
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFE6F6FF),
    onSecondaryContainer: c.ink,
    tertiary: c.gold,
    onTertiary: Colors.white,
    tertiaryContainer: const Color(0xFFF7E8D8),
    onTertiaryContainer: c.ink,
    error: c.error,
    onError: Colors.white,
    errorContainer: const Color(0xFFFFE6DF),
    onErrorContainer: c.ink,
    surface: c.background,
    onSurface: c.onSurface,
    onSurfaceVariant: c.textTertiary,
    surfaceContainerLowest: c.surfaceLowest,
    surfaceContainerLow: c.surfaceLow,
    surfaceContainer: c.surfaceContainer,
    surfaceContainerHigh: c.surfaceHigh,
    surfaceContainerHighest: const Color(0xFFE6E6EA),
    outline: c.outline,
    outlineVariant: c.outlineVariant,
    inverseSurface: c.inverseSurface,
    onInverseSurface: c.inverseOnSurface,
    inversePrimary: c.primaryContainer,
    shadow: const Color(0xFF001C30),
    scrim: c.scrim,
    surfaceTint: c.primary,
  );

  static ColorScheme _darkScheme(AppColors c) => ColorScheme(
    brightness: Brightness.dark,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primaryContainer,
    onPrimaryContainer: c.onPrimaryContainer,
    secondary: const Color(0xFFC9E1E5),
    onSecondary: c.ink,
    secondaryContainer: const Color(0xFF123B4A),
    onSecondaryContainer: c.onPrimaryContainer,
    tertiary: c.gold,
    onTertiary: c.ink,
    tertiaryContainer: const Color(0xFF4A3218),
    onTertiaryContainer: const Color(0xFFF7E8D8),
    error: c.error,
    onError: c.ink,
    errorContainer: const Color(0xFF5C2412),
    onErrorContainer: const Color(0xFFFFDAD0),
    surface: c.background,
    onSurface: c.onSurface,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerLowest: c.surfaceLowest,
    surfaceContainerLow: c.surfaceLow,
    surfaceContainer: c.surfaceContainer,
    surfaceContainerHigh: c.surfaceHigh,
    surfaceContainerHighest: const Color(0xFF38383C),
    outline: c.outline,
    outlineVariant: c.outlineVariant,
    inverseSurface: c.inverseSurface,
    onInverseSurface: c.inverseOnSurface,
    inversePrimary: const Color(0xFF003A5C),
    shadow: const Color(0xFF000000),
    scrim: c.scrim,
    surfaceTint: c.primary,
  );
}
