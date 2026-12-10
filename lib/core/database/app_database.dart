import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'schema.dart';

/// Owns the local SQLite connection.
///
/// Storage rules from CLONE_PLAN.md §6.1:
/// * WAL journal mode, foreign keys ON, `synchronous=NORMAL`.
/// * File-backed databases for the app; in-memory databases for tests.
/// * All schema changes go through numbered migrations in [Schema].
class AppDatabase {
  AppDatabase._(this.db, {required this.fts5Enabled});

  final Database db;
  final bool fts5Enabled;

  /// Installs the FFI SQLite implementation on desktop platforms.
  static void configurePlatformFactory() {
    if (kIsWeb) {
      return;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        // sqflite uses the platform SQLite implementation on mobile.
        break;
    }
  }

  static Future<AppDatabase> open({
    String? path,
    bool singleInstance = true,
  }) async {
    final String databasePath = path ?? inMemoryDatabasePath;
    final Database database = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: Schema.version,
        singleInstance: singleInstance,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (Database db, int version) async {
          await Schema.create(db);
        },
        onUpgrade: (Database db, int oldVersion, int newVersion) async {
          await Schema.upgrade(db, oldVersion, newVersion);
        },
        onOpen: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await db.execute('PRAGMA busy_timeout = 5000');
          if (databasePath != inMemoryDatabasePath) {
            await db.rawQuery('PRAGMA journal_mode = WAL');
          }
          await db.execute('PRAGMA synchronous = NORMAL');
        },
      ),
    );

    final bool ftsEnabled = await Schema.detectFts(database);
    return AppDatabase._(database, fts5Enabled: ftsEnabled);
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return db.transaction<T>(action);
  }

  Future<int> schemaVersion() async {
    final List<Map<String, Object?>> rows = await db.query(
      'app_meta',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>['schema_version'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 0;
    }
    return int.tryParse(rows.first['value'] as String? ?? '') ?? 0;
  }

  Future<void> close() => db.close();
}
