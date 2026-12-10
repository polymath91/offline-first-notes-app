import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import 'notes_dao.dart';

/// Reads and writes categories. Counts exclude archived and trashed notes.
class CategoriesDao {
  CategoriesDao(this._db);

  final Database _db;

  Future<List<Category>> list() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
SELECT c.*,
  (
    SELECT COUNT(*) FROM notes n
    WHERE n.category_id = c.id
      AND n.deleted_at IS NULL
      AND n.archived = 0
  ) AS note_count
FROM categories c
WHERE c.deleted_at IS NULL
ORDER BY c.sort_order ASC, c.name COLLATE NOCASE ASC
''');
    return rows.map(Category.fromRow).toList(growable: false);
  }

  Future<Category?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '''
SELECT c.*,
  (
    SELECT COUNT(*) FROM notes n
    WHERE n.category_id = c.id
      AND n.deleted_at IS NULL
      AND n.archived = 0
  ) AS note_count
FROM categories c
WHERE c.id = ? AND c.deleted_at IS NULL
LIMIT 1
''',
      <Object?>[id],
    );
    return rows.isEmpty ? null : Category.fromRow(rows.first);
  }

  Future<int> create({
    required String name,
    required String colorHex,
    String? description,
    String? icon,
    double? sortOrder,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    double order = sortOrder ?? 0;
    if (sortOrder == null) {
      final List<Map<String, Object?>> rows = await _db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM categories',
      );
      order = (rows.first['next'] as num?)?.toDouble() ?? 0;
    }
    return _db.insert('categories', <String, Object?>{
      'uuid': const Uuid().v4(),
      'name': name.trim(),
      'description': description?.trim(),
      'color': colorHex,
      'icon': icon,
      'sort_order': order,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> update(
    int id, {
    String? name,
    String? colorHex,
    String? description,
    String? icon,
    NotesDao? notes,
  }) async {
    final Map<String, Object?> values = <String, Object?>{
      'name': ?name?.trim(),
      'color': ?colorHex,
      'description': ?description?.trim(),
      'icon': ?icon,
      'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
    };
    if (values.length == 1) {
      return;
    }
    final List<int> affected = notes == null
        ? const <int>[]
        : (await _db.query(
            'notes',
            columns: <String>['id'],
            where: 'category_id = ?',
            whereArgs: <Object?>[id],
          )).map((Map<String, Object?> row) => row['id'] as int).toList();
    await _db.update(
      'categories',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    for (final int noteId in affected) {
      await notes!.refreshSearchIndex(noteId);
    }
  }

  /// Soft-deletes a category. Notes are moved to [moveToCategoryId] (or left
  /// uncategorized) and are never deleted with the category (F-035).
  Future<void> delete(
    int id, {
    int? moveToCategoryId,
    required NotesDao notes,
  }) async {
    final List<Map<String, Object?>> affected = await _db.query(
      'notes',
      columns: <String>['id'],
      where: 'category_id = ?',
      whereArgs: <Object?>[id],
    );
    await _db.transaction((Transaction txn) async {
      await txn.update(
        'notes',
        <String, Object?>{'category_id': moveToCategoryId},
        where: 'category_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.update(
        'categories',
        <String, Object?>{
          'deleted_at': DateTime.now().toUtc().millisecondsSinceEpoch,
          'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
    for (final Map<String, Object?> row in affected) {
      await notes.refreshSearchIndex(row['id'] as int);
    }
  }

  Future<void> reorder(List<int> orderedIds) async {
    await _db.transaction((Transaction txn) async {
      for (final (int index, int id) in orderedIds.indexed) {
        await txn.update(
          'categories',
          <String, Object?>{'sort_order': index.toDouble()},
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }
}
