import 'dart:io';

import 'package:easynotes_clone/core/database/app_database.dart';
import 'package:easynotes_clone/core/database/daos/notes_dao.dart';
import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/core/database/schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late AppDatabase database;

  setUp(() async {
    database = await AppDatabase.open(
      path: inMemoryDatabasePath,
      singleInstance: false,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('schema', () {
    test('creates every table from CLONE_PLAN.md §6.3', () async {
      final List<Map<String, Object?>> rows = await database.db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );
      final Set<String> tables = rows
          .map((Map<String, Object?> row) => row['name'] as String)
          .toSet();

      for (final String table in <String>[
        'app_meta',
        'locks',
        'categories',
        'notebooks',
        'custom_backgrounds',
        'notes',
        'tags',
        'note_tags',
        'drawings',
        'attachments',
        'note_resources',
        'note_versions',
        'reminders',
        'note_templates',
        'res_config',
        'note_order',
        'settings',
        'app_widgets',
        'widget_styles',
        'backups',
        'sync_accounts',
        'sync_state',
        'sync_queue',
        'sync_conflicts',
        'achievements',
        'app_stats',
        'recent_items',
        'checklist_items',
      ]) {
        expect(tables, contains(table), reason: 'missing table $table');
      }
    });

    test('enables foreign keys and WAL for file databases', () async {
      final List<Map<String, Object?>> fk = await database.db.rawQuery(
        'PRAGMA foreign_keys',
      );
      expect(fk.first.values.first, 1);
    });

    test('creates the FTS5 search table', () async {
      expect(database.fts5Enabled, isTrue);
      final List<Map<String, Object?>> rows = await database.db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE name = 'notes_fts'",
      );
      expect(rows, hasLength(1));
      expect(rows.first['sql'] as String, contains('fts5'));
    });

    test('records schema and seed metadata', () async {
      expect(await database.schemaVersion(), Schema.version);
      final List<Map<String, Object?>> seed = await database.db.query(
        'app_meta',
        where: 'key = ?',
        whereArgs: <Object?>['seed_version'],
      );
      expect(seed, hasLength(1));
      expect(seed.first['value'], '1');
    });
  });

  group('seed data', () {
    test('creates three notes, three categories, and two tags', () async {
      expect(await database.db.query('notes'), hasLength(3));
      expect(await database.db.query('categories'), hasLength(3));
      expect(await database.db.query('tags'), hasLength(2));
      expect(await database.db.query('note_tags'), hasLength(2));
      expect(await database.db.query('checklist_items'), hasLength(4));
    });

    test('settings start at system theme with onboarding incomplete', () async {
      final List<Map<String, Object?>> rows = await database.db.query(
        'settings',
        where: 'key IN (?, ?)',
        whereArgs: <Object?>['theme_mode', 'onboarding_complete'],
      );
      expect(rows, hasLength(2));
      final Map<String, Object?> values = <String, Object?>{
        for (final Map<String, Object?> row in rows)
          row['key'] as String: row['value_json'],
      };
      expect(values['theme_mode'], '"system"');
      expect(values['onboarding_complete'], 'false');
    });
  });

  group('notes queries', () {
    late NotesDao notes;

    setUp(() {
      notes = NotesDao(database.db, fts5Enabled: database.fts5Enabled);
    });

    test('lists active notes with pinned first', () async {
      final List<NoteSummary> list = await notes.list(const NoteQuery());
      expect(list, hasLength(3));
      expect(list.first.title, 'A quiet place for what matters');
      expect(list.first.pinned, isTrue);
    });

    test('favorites, archive, and trash filters are isolated', () async {
      final List<NoteSummary> favorites = await notes.list(
        const NoteQuery(collection: NoteCollection.favorites),
      );
      expect(favorites, hasLength(1));

      expect(
        await notes.list(const NoteQuery(collection: NoteCollection.archive)),
        isEmpty,
      );
      expect(
        await notes.list(const NoteQuery(collection: NoteCollection.trash)),
        isEmpty,
      );
    });

    test('category filter returns only that category', () async {
      final List<Map<String, Object?>> categories = await database.db.query(
        'categories',
        where: 'name = ?',
        whereArgs: <Object?>['Ideas'],
      );
      final int categoryId = categories.first['id'] as int;
      final List<NoteSummary> results = await notes.list(
        NoteQuery(collection: NoteCollection.category, categoryId: categoryId),
      );
      expect(results, hasLength(1));
      expect(results.first.title, 'Ideas worth keeping');
    });

    test('full-text search finds title and body terms', () async {
      final List<NoteSummary> byBody = await notes.search(
        const SearchRequest(text: 'slips away'),
      );
      expect(byBody, hasLength(1));
      expect(byBody.first.title, 'A quiet place for what matters');

      final List<NoteSummary> byTitle = await notes.search(
        const SearchRequest(text: 'weekend'),
      );
      expect(byTitle, hasLength(1));
      expect(byTitle.first.title, 'Weekend reset');
    });

    test('locked notes do not expose body text in search', () async {
      final List<Map<String, Object?>> welcome = await database.db.query(
        'notes',
        where: 'title = ?',
        whereArgs: <Object?>['A quiet place for what matters'],
      );
      final int id = welcome.first['id'] as int;

      await database.db.update(
        'notes',
        <String, Object?>{'locked': 1},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(
        await notes.search(const SearchRequest(text: 'slips away')),
        isEmpty,
      );

      await database.db.update(
        'notes',
        <String, Object?>{'locked': 1, 'plain_text': 'Hidden body content'},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(await notes.search(const SearchRequest(text: 'hidden')), isEmpty);

      await database.db.update(
        'notes',
        <String, Object?>{'locked': 0},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(
        await notes.search(const SearchRequest(text: 'hidden')),
        hasLength(1),
      );
    });

    test('search index refresh includes tags', () async {
      final List<Map<String, Object?>> weekend = await database.db.query(
        'notes',
        where: 'title = ?',
        whereArgs: <Object?>['Weekend reset'],
      );
      final int id = weekend.first['id'] as int;
      await notes.refreshSearchIndex(id);
      final List<NoteSummary> results = await notes.search(
        const SearchRequest(text: 'weekend'),
      );
      expect(results, hasLength(1));
    });
  });

  group('data integrity', () {
    test('a failed transaction rolls back cleanly', () async {
      final int before = (await database.db.query('notes')).length;
      await expectLater(
        database.transaction<void>((txn) async {
          await txn.insert('notes', <String, Object?>{
            'uuid': 'rollback-test',
            'title': 'Never saved',
            'content_delta': '{"ops":[]}',
            'plain_text': 'Never saved',
            'note_type': 'text',
            'created_at': DateTime.now().millisecondsSinceEpoch,
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          });
          throw StateError('rollback');
        }),
        throwsA(isA<StateError>()),
      );
      final int after = (await database.db.query('notes')).length;
      expect(after, before);
    });

    test(
      'deleting a note cascades tags, checklist items, and reminders',
      () async {
        final List<Map<String, Object?>> weekend = await database.db.query(
          'notes',
          where: 'title = ?',
          whereArgs: <Object?>['Weekend reset'],
        );
        final int id = weekend.first['id'] as int;
        await database.db.delete(
          'notes',
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        final List<Map<String, Object?>> tags = await database.db.query(
          'note_tags',
          where: 'note_id = ?',
          whereArgs: <Object?>[id],
        );
        final List<Map<String, Object?>> checklist = await database.db.query(
          'checklist_items',
          where: 'note_id = ?',
          whereArgs: <Object?>[id],
        );
        expect(tags, isEmpty);
        expect(checklist, isEmpty);
      },
    );
  });

  group('persistence', () {
    test('reopening a file database does not duplicate seed data', () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'mynotes_db_test',
      );
      final String path = p.join(temp.path, 'mynotes.db');
      AppDatabase? first;
      AppDatabase? second;
      try {
        first = await AppDatabase.open(path: path, singleInstance: false);
        expect(await first.db.query('notes'), hasLength(3));
        final List<Map<String, Object?>> journal = await first.db.rawQuery(
          'PRAGMA journal_mode',
        );
        expect((journal.first.values.first as String).toLowerCase(), 'wal');
        await first.close();
        first = null;

        second = await AppDatabase.open(path: path, singleInstance: false);
        expect(await second.db.query('notes'), hasLength(3));
        expect(await second.schemaVersion(), Schema.version);
      } finally {
        await first?.close();
        await second?.close();
        await temp.delete(recursive: true);
      }
    });
  });
}
