import 'package:easynotes_clone/core/theme/app_colors.dart';
import 'package:easynotes_clone/core/theme/app_theme.dart';
import 'package:easynotes_clone/core/widgets/palette_grid.dart';
import 'package:easynotes_clone/features/settings/theme_gallery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('theme gallery exposes tokens and the 120-swatch grid', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(wrapScreen(const ThemeGalleryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Theme gallery'), findsOneWidget);
    expect(find.text('Brand palette'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('120-swatch picker palette'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(PaletteGrid), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Layout direction'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Layout direction'), findsOneWidget);
  });

  test(
    'light and dark themes carry the AppColors extension and exact roles',
    () {
      final ThemeData light = AppTheme.light();
      final ThemeData dark = AppTheme.dark();

      final AppColors? lightColors = light.extension<AppColors>();
      final AppColors? darkColors = dark.extension<AppColors>();

      expect(lightColors, isNotNull);
      expect(darkColors, isNotNull);
      expect(light.colorScheme.primary, const Color(0xFF149EFE));
      expect(light.scaffoldBackgroundColor, const Color(0xFFFFFCF8));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF121214));
      expect(dark.colorScheme.primary, const Color(0xFF4AA6FF));
      expect(light.textTheme.bodyLarge?.fontFamily, 'Manrope');
      expect(light.textTheme.displayLarge?.fontSize, 40);
      expect(light.textTheme.bodyLarge?.fontSize, 16);
      expect(light.textTheme.labelSmall?.fontSize, 10);
    },
  );
}
