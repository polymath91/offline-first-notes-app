import 'dart:io';

import 'package:easynotes_clone/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('v1 tags gain a sort_order column without losing rows', () async {
    final Directory temp = await Directory.systemTemp.createTemp(
      'mynotes_migration',
    );
    final String path = p.join(temp.path, 'mynotes.db');
    AppDatabase? upgraded;
    try {
      final Database v1 = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (Database db, int version) async {
            await db.execute('''
CREATE TABLE tags (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL COLLATE NOCASE,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL
)
''');
            await db.insert('tags', <String, Object?>{
              'uuid': 'existing-tag',
              'name': 'legacy',
              'color': '#149EFE',
              'created_at': 1,
            });
          },
        ),
      );
      await v1.close();

      upgraded = await AppDatabase.open(path: path, singleInstance: false);
      final List<Map<String, Object?>> columns = await upgraded.db.rawQuery(
        'PRAGMA table_info(tags)',
      );
      expect(
        columns.map((Map<String, Object?> column) => column['name']),
        contains('sort_order'),
      );
      final List<Map<String, Object?>> rows = await upgraded.db.query('tags');
      expect(rows, hasLength(1));
      expect(rows.single['name'], 'legacy');
      expect(rows.single['sort_order'], 0);
    } finally {
      await upgraded?.close();
      await temp.delete(recursive: true);
    }
  });
}
