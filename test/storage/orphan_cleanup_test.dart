import 'dart:io';

import 'package:easynotes_clone/core/database/app_database.dart';
import 'package:easynotes_clone/core/storage/app_paths.dart';
import 'package:easynotes_clone/core/storage/orphan_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'removes unreferenced attachment files and reports missing ones',
    () async {
      final Directory root = await Directory.systemTemp.createTemp(
        'mynotes_orphans',
      );
      final AppDatabase database = await AppDatabase.open(
        path: inMemoryDatabasePath,
        singleInstance: false,
      );
      addTearDown(() async {
        await database.close();
        await root.delete(recursive: true);
      });

      final AppPaths paths = AppPaths(root);
      await paths.ensureLayout();

      final Directory noteDir = Directory(
        p.join(paths.attachments.path, 'note-a'),
      );
      await noteDir.create(recursive: true);
      final File kept = File(p.join(noteDir.path, 'kept.txt'));
      await kept.writeAsString('keep me');
      final File orphan = File(p.join(noteDir.path, 'orphan.txt'));
      await orphan.writeAsString('delete me');

      final int noteId = await database.db.insert('notes', <String, Object?>{
        'uuid': 'note-a',
        'title': 'Note A',
        'content_delta': '{"ops":[]}',
        'plain_text': '',
        'note_type': 'text',
        'created_at': 1,
        'updated_at': 1,
      });
      await database.db.insert('attachments', <String, Object?>{
        'uuid': 'attachment-a',
        'note_id': noteId,
        'kind': 'file',
        'local_path': paths.relativePath(kept.path),
        'created_at': 1,
      });
      await database.db.insert('attachments', <String, Object?>{
        'uuid': 'attachment-missing',
        'note_id': noteId,
        'kind': 'file',
        'local_path': 'attachments/note-a/missing.txt',
        'created_at': 1,
      });

      final OrphanCleanupReport report = await OrphanCleanupService(
        database: database,
        paths: paths,
      ).run();

      expect(report.filesKept, 1);
      expect(report.filesRemoved, 1);
      expect(report.missingFiles, 1);
      expect(await kept.exists(), isTrue);
      expect(await orphan.exists(), isFalse);
    },
  );
}
