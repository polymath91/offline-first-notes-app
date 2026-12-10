import 'package:easynotes_clone/core/localization/generated/app_localizations.dart';
import 'package:easynotes_clone/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wraps a screen with the real themes, localization delegates, and a
/// ProviderScope. Tests that need data override providers before pumping.
Widget wrapScreen(
  Widget child, {
  ThemeData? theme,
  TextDirection? textDirection,
  List<Override> overrides = const <Override>[],
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: theme ?? AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Directionality(
        textDirection: textDirection ?? TextDirection.ltr,
        child: child,
      ),
    ),
  );
}

/// Applies a deterministic phone or tablet surface for the duration of a test.
void setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
