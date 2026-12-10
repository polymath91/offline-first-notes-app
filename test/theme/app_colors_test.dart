import 'package:easynotes_clone/core/theme/app_colors.dart';
import 'package:easynotes_clone/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('brand colors', () {
    test('matches the exact observed brand palette', () {
      expect(AppColors.light.primary, const Color(0xFF149EFE));
      expect(AppColors.light.primaryDark, const Color(0xFF001C30));
      expect(AppColors.light.ink, const Color(0xFF001C30));
      expect(AppColors.light.background, const Color(0xFFFFFCF8));
      expect(AppColors.light.paperAlt, const Color(0xFFF8F6F4));
      expect(AppColors.light.surfaceContainer, const Color(0xFFF2F2F4));
      expect(AppColors.light.divider, const Color(0xFFEDEFEF));
    });

    test('exposes the documented text opacity ramp', () {
      expect(AppColors.light.textSecondary, const Color(0xB3001C30));
      expect(AppColors.light.textTertiary, const Color(0x8A001C30));
      expect(AppColors.light.textDisabled, const Color(0x66001C30));
      expect(AppColors.light.textHint, const Color(0x3D001C30));
    });

    test('dark theme uses the observed dark surfaces', () {
      expect(AppColors.dark.background, const Color(0xFF121214));
      expect(AppColors.dark.surfaceLow, const Color(0xFF1F1F21));
      expect(AppColors.dark.surfaceContainer, const Color(0xFF27272A));
      expect(AppColors.dark.primary, const Color(0xFF4AA6FF));
      expect(AppColors.dark.onSurface, const Color(0xFFFFFFFF));
    });
  });

  group('120-swatch palette', () {
    test('has twelve rows of ten swatches', () {
      expect(AppPalette.swatches, hasLength(12));
      for (final List<Color> row in AppPalette.swatches) {
        expect(row, hasLength(10));
      }
      expect(AppPalette.flat, hasLength(120));
    });

    test('first and last swatches match the plan', () {
      expect(AppPalette.swatches.first.first, const Color(0xFFD2EEFD));
      expect(AppPalette.swatches.last.first, const Color(0xFFD6D6D6));
      expect(AppPalette.swatches.last.last, const Color(0xFF000000));
      expect(AppPalette.swatches[5][6], const Color(0xFFF4C944));
    });

    test('hex formatting round-trips', () {
      expect(AppPalette.hex(const Color(0xFF149EFE)), '#FF149EFE');
      expect(AppPalette.shortHex(const Color(0xFF149EFE)), '#149EFE');
    });
  });

  group('drawing and category presets', () {
    test('contain the observed colors', () {
      expect(AppPalette.drawingPens, hasLength(7));
      expect(AppPalette.drawingPens.first, const Color(0xFF252525));
      expect(AppPalette.drawingPens.last, const Color(0xFFA03DF6));
      expect(AppPalette.categoryPresets, hasLength(8));
      expect(AppPalette.categoryPresets.first, const Color(0xFF149EFE));
    });
  });
}
