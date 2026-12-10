import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/features/search/search_providers.dart';
import 'package:easynotes_clone/features/search/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  final NoteSummary weekend = NoteSummary(
    id: 7,
    uuid: 'weekend-note',
    title: 'Weekend reset',
    plainText: 'Water the plants and plan meals.',
    noteType: 'checklist',
    categoryId: 1,
    categoryName: 'Personal',
    categoryColorHex: '#149EFE',
    pinned: false,
    favorite: false,
    archived: false,
    locked: false,
    hasChecklist: true,
    wordCount: 6,
    updatedAt: DateTime.now().toUtc(),
  );

  List<Override> overrides() {
    return <Override>[
      searchHistoryEnabledProvider.overrideWith((ref) async => true),
      searchHistoryProvider.overrideWith((ref) async => <String>['garden']),
      searchCategoriesProvider.overrideWith((ref) async => <Category>[]),
      searchTagsProvider.overrideWith((ref) async => <Tag>[]),
      searchResultsProvider.overrideWith((ref) async {
        final SearchRequest request = ref.watch(searchRequestProvider);
        if (request.text.toLowerCase().contains('weekend') ||
            request.text.toLowerCase().contains('garden')) {
          return <NoteSummary>[weekend];
        }
        return const <NoteSummary>[];
      }),
    ];
  }

  testWidgets('search debounces, highlights, and shows results', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(
      wrapScreen(const SearchScreen(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'weekend');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();

    expect(find.text('1 result'), findsOneWidget);
    expect(find.text('Weekend reset', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('Water the plants', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('recent searches fill the query and no-results state appears', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(
      wrapScreen(const SearchScreen(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent searches'), findsOneWidget);
    await tester.tap(find.text('garden'));
    await tester.pumpAndSettle();
    expect(find.text('1 result'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nothing matches');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    expect(find.text('Nothing matched'), findsOneWidget);
  });
}
