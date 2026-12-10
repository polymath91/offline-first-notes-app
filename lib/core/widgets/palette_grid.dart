import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_radius.dart';

/// The shared 120-swatch color grid from CLONE_PLAN.md §3.6.A.
class PaletteGrid extends StatelessWidget {
  const PaletteGrid({
    super.key,
    this.swatches = AppPalette.swatches,
    this.selectedColor,
    this.onSelected,
    this.crossAxisCount = 10,
  });

  final List<List<Color>> swatches;
  final Color? selectedColor;
  final ValueChanged<Color>? onSelected;
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = <Color>[
      for (final List<Color> row in swatches) ...row,
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: colors.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemBuilder: (BuildContext context, int index) {
        final Color color = colors[index];
        final bool selected =
            selectedColor != null &&
            selectedColor!.toARGB32() == color.toARGB32();
        return _Swatch(
          color: color,
          selected: selected,
          onTap: onSelected == null ? null : () => onSelected!(color),
        );
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Brightness swatchBrightness = ThemeData.estimateBrightnessForColor(
      color,
    );
    final Color checkColor = swatchBrightness == Brightness.dark
        ? Colors.white
        : colors.ink;

    return Semantics(
      label: AppPalette.shortHex(color),
      button: onTap != null,
      selected: selected,
      child: Tooltip(
        message: AppPalette.shortHex(color),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.smAll,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.smAll,
              border: Border.all(
                color: selected
                    ? colors.textPrimary
                    : colors.textHint.withValues(alpha: 0.18),
                width: selected ? 2 : 1,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: checkColor.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: checkColor,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
