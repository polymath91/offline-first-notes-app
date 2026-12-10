import 'package:easynotes_clone/features/onboarding/welcome_guide_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('welcome guide renders page one and advances pages', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(wrapScreen(const WelcomeGuideScreen()));
    await tester.pumpAndSettle();

    expect(find.text('A quiet place for what matters'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Write it your way'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('A quiet place for what matters'), findsOneWidget);
  });

  testWidgets('last page shows the start action', (WidgetTester tester) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(wrapScreen(const WelcomeGuideScreen()));
    await tester.pumpAndSettle();

    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Yours, and only yours'), findsOneWidget);
    expect(find.text('Start writing'), findsOneWidget);
  });

  testWidgets('welcome guide renders on a tablet surface', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(1024, 768));
    await tester.pumpWidget(wrapScreen(const WelcomeGuideScreen()));
    await tester.pumpAndSettle();
    expect(find.text('A quiet place for what matters'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('welcome guide renders in RTL', (WidgetTester tester) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(
      wrapScreen(const WelcomeGuideScreen(), textDirection: TextDirection.rtl),
    );
    await tester.pumpAndSettle();
    expect(find.text('A quiet place for what matters'), findsOneWidget);
  });
}
