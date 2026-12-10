import 'package:easynotes_clone/core/database/daos/notes_dao.dart';
import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/features/home/home_providers.dart';
import 'package:easynotes_clone/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  final DateTime now = DateTime.now().toUtc();
  final List<NoteSummary> seedNotes = <NoteSummary>[
    NoteSummary(
      id: 1,
      uuid: 'note-1',
      title: 'A quiet place for what matters',
      plainText: 'Capture a thought before it slips away.',
      noteType: 'text',
      categoryId: 1,
      categoryName: 'Personal',
      categoryColorHex: '#149EFE',
      pinned: true,
      favorite: true,
      archived: false,
      locked: false,
      hasChecklist: false,
      wordCount: 12,
      updatedAt: now,
    ),
    NoteSummary(
      id: 2,
      uuid: 'note-2',
      title: 'Weekend reset',
      plainText: 'Water the plants, plan meals, call family.',
      noteType: 'checklist',
      categoryId: 1,
      categoryName: 'Personal',
      categoryColorHex: '#149EFE',
      pinned: false,
      favorite: false,
      archived: false,
      locked: false,
      hasChecklist: true,
      wordCount: 8,
      updatedAt: now.subtract(const Duration(hours: 2)),
    ),
    NoteSummary(
      id: 3,
      uuid: 'note-3',
      title: 'Ideas worth keeping',
      plainText: 'A tiny app for the shape of a day.',
      noteType: 'rich',
      categoryId: 2,
      categoryName: 'Ideas',
      categoryColorHex: '#7E51F4',
      pinned: false,
      favorite: false,
      archived: false,
      locked: false,
      hasChecklist: false,
      wordCount: 9,
      updatedAt: now.subtract(const Duration(hours: 4)),
    ),
  ];
  const List<Category> categories = <Category>[
    Category(
      id: 1,
      uuid: 'category-1',
      name: 'Personal',
      colorHex: '#149EFE',
      sortOrder: 0,
      noteCount: 2,
    ),
    Category(
      id: 2,
      uuid: 'category-2',
      name: 'Ideas',
      colorHex: '#7E51F4',
      sortOrder: 1,
      noteCount: 1,
    ),
  ];
  const List<Tag> tags = <Tag>[
    Tag(id: 1, uuid: 'tag-1', name: 'ideas', colorHex: '#7E51F4', noteCount: 1),
    Tag(
      id: 2,
      uuid: 'tag-2',
      name: 'weekend',
      colorHex: '#36D057',
      noteCount: 1,
    ),
  ];

  List<Override> homeOverrides() {
    return <Override>[
      homeNotesProvider.overrideWith((ref) async {
        final HomeFilter filter = ref.watch(homeFilterProvider);
        if (filter.section == HomeSection.trash) {
          return const <NoteSummary>[];
        }
        return seedNotes;
      }),
      homeCategoriesProvider.overrideWith((ref) async => categories),
      homeTagsProvider.overrideWith((ref) async => tags),
      homeCountsProvider.overrideWith(
        (ref) async => const <NoteCollection, int>{
          NoteCollection.all: 3,
          NoteCollection.favorites: 1,
          NoteCollection.archive: 0,
          NoteCollection.trash: 0,
        },
      ),
    ];
  }

  testWidgets('home shell renders notes and navigates categories', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(
      wrapScreen(const HomeScreen(), overrides: homeOverrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('All notes'), findsOneWidget);
    expect(find.text('A quiet place for what matters'), findsOneWidget);
    expect(find.text('Weekend reset'), findsOneWidget);
    expect(find.text('Ideas worth keeping'), findsOneWidget);
    expect(find.text('New note'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('CATEGORIES'), findsOneWidget);
    expect(find.text('Personal'), findsWidgets);
    expect(find.text('#ideas'), findsWidgets);

    await tester.tap(find.text('Trash'));
    await tester.pumpAndSettle();

    expect(find.text('Trash is empty'), findsOneWidget);
    expect(
      find.text(
        'Deleted notes rest here for 30 days before being removed permanently.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('home shell lays out the persistent sidebar on wide screens', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(1280, 800));
    await tester.pumpWidget(
      wrapScreen(const HomeScreen(), overrides: homeOverrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('All notes'), findsNWidgets(2));
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('A quiet place for what matters'), findsWidgets);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
  });
}
