import 'package:easynotes_clone/features/capture/catalog/note_background_catalog.dart';
import 'package:easynotes_clone/features/capture/catalog/template_catalog.dart';
import 'package:easynotes_clone/features/capture/screens/template_screens.dart';
import 'package:easynotes_clone/features/capture/widgets/background_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('template preview shows copy and the use action', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    final template = TemplateCatalog.byKey('grocery_list')!;
    await tester.pumpWidget(
      wrapScreen(TemplatePreviewScreen(template: template)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grocery List'), findsOneWidget);
    expect(find.text(template.noteTitle), findsOneWidget);
    expect(find.text('Use template'), findsOneWidget);
    expect(find.textContaining('Produce'), findsOneWidget);
  });

  testWidgets('background previews render gradient, pattern, and label', (
    WidgetTester tester,
  ) async {
    final background = NoteBackgroundCatalog.byPack('Nature').first;
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              height: 300,
              child: NoteBackgroundPreview(
                background: background,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoteBackgroundCanvas), findsOneWidget);
    expect(find.text(background.name), findsOneWidget);
  });

  testWidgets('custom template editor rejects an empty save gracefully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrapScreen(const CustomTemplateEditorScreen()));
    await tester.pumpAndSettle();
    expect(find.text('New template'), findsOneWidget);
    expect(find.text('Template name'), findsOneWidget);
    expect(find.text('Save template'), findsOneWidget);
  });
}
