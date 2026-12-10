import 'package:easynotes_clone/core/database/app_database.dart';
import 'package:easynotes_clone/core/database/daos/categories_dao.dart';
import 'package:easynotes_clone/core/database/daos/notes_dao.dart';
import 'package:easynotes_clone/core/database/daos/settings_dao.dart';
import 'package:easynotes_clone/core/database/daos/tags_dao.dart';
import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/core/database/note_document_codec.dart';
import 'package:easynotes_clone/core/settings/editor_draft_repository.dart';
import 'package:easynotes_clone/core/settings/search_history_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late AppDatabase database;
  late NotesDao notes;
  late CategoriesDao categories;
  late TagsDao tags;

  setUp(() async {
    database = await AppDatabase.open(
      path: inMemoryDatabasePath,
      singleInstance: false,
    );
    notes = NotesDao(database.db, fts5Enabled: database.fts5Enabled);
    categories = CategoriesDao(database.db);
    tags = TagsDao(database.db);
    // Start each test from an empty note set; seed categories/tags/settings
    // remain available for reference data.
    await database.db.delete('notes');
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> createNote({
    String title = 'New note',
    String text = 'Body text',
    NoteType type = NoteType.rich,
    int? categoryId,
  }) {
    return notes.create(
      NewNote(
        title: title,
        contentDelta: type == NoteType.checklist
            ? NoteDocumentCodec.textToChecklistDelta(text)
            : NoteDocumentCodec.textDelta(text),
        plainText: text,
        noteType: type,
        categoryId: categoryId,
      ),
    );
  }

  group('note writes', () {
    test('create derives plain text, search row, and word count', () async {
      final int id = await createNote(
        title: 'Garden plan',
        text: 'Water the ferns and basil',
      );
      final Note? note = await notes.byId(id);
      expect(note, isNotNull);
      expect(note!.title, 'Garden plan');
      expect(note.plainText, 'Water the ferns and basil');
      expect(note.wordCount, 5);
      expect(note.contentHtml, contains('Water the ferns'));
      expect(
        (await notes.search(const SearchRequest(text: 'basil'))).single.id,
        id,
      );
    });

    test('update replaces content and refreshes FTS', () async {
      final int id = await createNote(
        title: 'Garden plan',
        text: 'Water the ferns and basil',
      );
      await notes.updateContent(
        id,
        title: 'Garden plan, revised',
        contentDelta: NoteDocumentCodec.textDelta('Water the roses'),
        noteType: NoteType.rich,
      );
      final Note? note = await notes.byId(id);
      expect(note!.title, 'Garden plan, revised');
      expect(note.plainText, 'Water the roses');
      expect(await notes.search(const SearchRequest(text: 'basil')), isEmpty);
      expect(
        (await notes.search(const SearchRequest(text: 'roses'))).single.id,
        id,
      );
    });

    test('tags and categories participate in search', () async {
      final int categoryId = await categories.create(
        name: 'Garden',
        colorHex: '#36D057',
      );
      final int tagId = await tags.create(
        name: 'outdoors',
        colorHex: '#36D057',
      );
      final int id = await createNote(
        title: 'Planting',
        text: 'Sow seeds',
        categoryId: categoryId,
      );
      await notes.setTags(id, <int>[tagId]);
      expect(
        (await notes.search(const SearchRequest(text: 'outdoors'))).single.id,
        id,
      );
      expect(
        (await notes.search(const SearchRequest(text: 'Garden'))).single.id,
        id,
      );

      await tags.update(tagId, name: 'plantcare', notes: notes);
      expect(
        await notes.search(const SearchRequest(text: 'outdoors')),
        isEmpty,
      );
      expect(
        (await notes.search(const SearchRequest(text: 'plantcare'))).single.id,
        id,
      );

      await categories.update(categoryId, name: 'Backyard', notes: notes);
      expect(await notes.search(const SearchRequest(text: 'Garden')), isEmpty);
      expect(
        (await notes.search(const SearchRequest(text: 'Backyard'))).single.id,
        id,
      );

      await tags.delete(tagId, notes: notes);
      expect(
        await notes.search(const SearchRequest(text: 'plantcare')),
        isEmpty,
      );
      expect(await notes.byId(id), isNotNull);
    });

    test('delete with move keeps notes and clears their category', () async {
      final int categoryId = await categories.create(
        name: 'Temporary',
        colorHex: '#149EFE',
      );
      final int id = await createNote(categoryId: categoryId);
      await categories.delete(categoryId, notes: notes);
      final Note? note = await notes.byId(id);
      expect(note, isNotNull);
      expect(note!.categoryId, isNull);
      expect(
        (await categories.list()).where((Category c) => c.id == categoryId),
        isEmpty,
      );
    });

    test(
      'pin, favorite, archive, trash, restore, and permanent delete',
      () async {
        final int id = await createNote(title: 'Lifecycle');
        await notes.setPinned(id, true);
        await notes.setFavorite(id, true);
        var counts = await notes.collectionCounts();
        expect(counts[NoteCollection.pinned], 1);
        expect(counts[NoteCollection.favorites], 1);

        await notes.setArchived(<int>[id], true);
        counts = await notes.collectionCounts();
        expect(counts[NoteCollection.all], 0);
        expect(counts[NoteCollection.archive], 1);
        expect(
          (await notes.list(
            const NoteQuery(collection: NoteCollection.archive),
          )).single.id,
          id,
        );

        await notes.trash(<int>[id]);
        counts = await notes.collectionCounts();
        expect(counts[NoteCollection.trash], 1);
        expect((await notes.byId(id))!.isTrashed, isTrue);

        await notes.restore(<int>[id]);
        counts = await notes.collectionCounts();
        expect(counts[NoteCollection.trash], 0);
        expect(counts[NoteCollection.all], 1);

        await notes.trash(<int>[id]);
        await notes.deleteForever(<int>[id]);
        expect(await notes.byId(id), isNull);
      },
    );

    test('trash purge removes notes older than the retention window', () async {
      final int id = await createNote(title: 'Old trash');
      await notes.trash(<int>[id]);
      await database.db.update(
        'notes',
        <String, Object?>{
          'deleted_at': DateTime.now()
              .subtract(const Duration(days: 31))
              .millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(await notes.purgeExpiredTrash(), 1);
      expect(await notes.byId(id), isNull);
    });

    test('duplicate copies content, tags, and checklist rows', () async {
      final int tagId = await tags.create(name: 'copy', colorHex: '#7E51F4');
      final int id = await createNote(
        title: 'Packing',
        text: 'Passport\nCharger',
        type: NoteType.checklist,
      );
      await notes.setTags(id, <int>[tagId]);
      final int copyId = await notes.duplicate(id);
      final Note copy = (await notes.byId(copyId))!;
      expect(copy.title, 'Packing (copy)');
      expect(copy.type, NoteType.checklist);
      expect(copy.tags.map((Tag tag) => tag.name), contains('copy'));
      expect(await notes.checklistItems(copyId), hasLength(2));
    });

    test(
      'checklist toggles update canonical Delta and mirrored rows',
      () async {
        final int id = await createNote(
          title: 'Weekend',
          text: 'Water plants\nCall family',
          type: NoteType.checklist,
        );
        await notes.setChecklistItemChecked(id, 1, true);
        final Note note = (await notes.byId(id))!;
        final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
          note.contentDelta,
        );
        expect(items[1].checked, isTrue);
        expect((await notes.checklistItems(id))[1].checked, isTrue);
      },
    );

    test('version snapshots can be listed and restored', () async {
      final int id = await createNote(title: 'Draft', text: 'First version');
      await notes.snapshotVersion(id, reason: 'manual');
      await notes.updateContent(
        id,
        title: 'Draft',
        contentDelta: NoteDocumentCodec.textDelta('Second version'),
        noteType: NoteType.rich,
      );
      final List<NoteVersion> versions = await notes.versions(id);
      expect(versions, isNotEmpty);
      await notes.restoreVersion(id, versions.first.id);
      final Note note = (await notes.byId(id))!;
      expect(note.plainText, 'First version');
    });

    test('reorder and custom sort respect the saved order', () async {
      final int first = await createNote(title: 'Alpha');
      final int second = await createNote(title: 'Beta');
      final int third = await createNote(title: 'Gamma');
      await notes.reorder(<int>[third, first, second]);
      final List<NoteSummary> custom = await notes.list(
        const NoteQuery(sort: NoteSort.custom, ascending: true),
      );
      expect(custom.map((NoteSummary note) => note.id), <int>[
        third,
        first,
        second,
      ]);

      final List<NoteSummary> alphabetical = await notes.list(
        const NoteQuery(sort: NoteSort.titleAsc),
      );
      expect(alphabetical.first.title, 'Alpha');
    });

    test('search honors type, attachment, lock, and scope filters', () async {
      final int richId = await createNote(
        title: 'Rich note',
        text: 'Alpha body',
        type: NoteType.rich,
      );
      final int checkId = await createNote(
        title: 'Check note',
        text: 'Beta body',
        type: NoteType.checklist,
      );
      await notes.addAttachment(
        noteId: checkId,
        kind: 'file',
        localPath: 'attachments/check.txt',
      );
      await notes.setLocked(richId, true);

      expect(
        (await notes.search(
          const SearchRequest(noteType: NoteType.checklist),
        )).single.id,
        checkId,
      );
      expect(
        (await notes.search(
          const SearchRequest(hasAttachments: true, text: 'Beta'),
        )).single.id,
        checkId,
      );
      expect(
        (await notes.search(
          const SearchRequest(locked: true, text: 'Rich'),
        )).single.id,
        richId,
      );
      // Locked bodies stay out of full-text results.
      expect(
        await notes.search(const SearchRequest(text: 'Alpha body')),
        isEmpty,
      );
      await notes.setArchived(<int>[checkId], true);
      expect(
        await notes.search(const SearchRequest(text: 'Beta body')),
        isEmpty,
      );
      expect(
        (await notes.search(
          const SearchRequest(text: 'Beta body', scope: SearchScope.archived),
        )).single.id,
        checkId,
      );
    });
  });

  group('settings repositories', () {
    test('search history keeps 20 unique recent entries', () async {
      final SearchHistoryRepository history = SearchHistoryRepository(
        SettingsDao(database.db),
      );
      for (int i = 0; i < 22; i++) {
        await history.add('query $i');
      }
      await history.add('query 5');
      final List<String> recent = await history.recent();
      expect(recent, hasLength(20));
      expect(recent.first, 'query 5');
      expect(recent.where((String value) => value == 'query 5'), hasLength(1));
      await history.clear();
      expect(await history.recent(), isEmpty);
    });

    test('editor drafts round-trip and clear', () async {
      final EditorDraftRepository drafts = EditorDraftRepository(
        SettingsDao(database.db),
      );
      final EditorDraft draft = EditorDraft(
        title: 'Recovered',
        contentDelta: NoteDocumentCodec.textDelta('Unsaved body'),
        noteType: NoteType.rich,
        savedAt: DateTime.now().toUtc(),
        categoryId: 3,
      );
      await drafts.save(draft);
      final EditorDraft? loaded = await drafts.load();
      expect(loaded, isNotNull);
      expect(loaded!.title, 'Recovered');
      expect(loaded.categoryId, 3);
      expect(NoteDocumentCodec.plainText(loaded.contentDelta), 'Unsaved body');
      await drafts.clear();
      expect(await drafts.load(), isNull);
    });
  });
}
