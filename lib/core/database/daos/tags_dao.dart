import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import 'notes_dao.dart';

/// Reads and writes tags with active-note counts.
class TagsDao {
  TagsDao(this._db);

  final Database _db;

  Future<List<Tag>> list() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
SELECT t.*,
  (
    SELECT COUNT(*)
    FROM note_tags nt
    JOIN notes n ON n.id = nt.note_id
    WHERE nt.tag_id = t.id
      AND n.deleted_at IS NULL
      AND n.archived = 0
  ) AS note_count
FROM tags t
ORDER BY t.sort_order ASC, t.name COLLATE NOCASE ASC
''');
    return rows.map(Tag.fromRow).toList(growable: false);
  }

  Future<Tag?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '''
SELECT t.*,
  (
    SELECT COUNT(*)
    FROM note_tags nt
    JOIN notes n ON n.id = nt.note_id
    WHERE nt.tag_id = t.id
      AND n.deleted_at IS NULL
      AND n.archived = 0
  ) AS note_count
FROM tags t
WHERE t.id = ?
LIMIT 1
''',
      <Object?>[id],
    );
    return rows.isEmpty ? null : Tag.fromRow(rows.first);
  }

  Future<Tag?> byName(String name) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT * FROM tags WHERE name = ? COLLATE NOCASE LIMIT 1',
      <Object?>[name.trim()],
    );
    return rows.isEmpty ? null : Tag.fromRow(rows.first);
  }

  Future<int> create({
    required String name,
    required String colorHex,
    double? sortOrder,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    double order = sortOrder ?? 0;
    if (sortOrder == null) {
      final List<Map<String, Object?>> rows = await _db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM tags',
      );
      order = (rows.first['next'] as num?)?.toDouble() ?? 0;
    }
    return _db.insert('tags', <String, Object?>{
      'uuid': const Uuid().v4(),
      'name': name.trim(),
      'color': colorHex,
      'sort_order': order,
      'created_at': now,
    });
  }

  /// Creates the tag if the (case-insensitive) name is new.
  Future<int> findOrCreate({
    required String name,
    required String colorHex,
  }) async {
    final Tag? existing = await byName(name);
    if (existing != null) {
      return existing.id;
    }
    return create(name: name, colorHex: colorHex);
  }

  Future<void> update(
    int id, {
    String? name,
    String? colorHex,
    NotesDao? notes,
  }) async {
    final Map<String, Object?> values = <String, Object?>{
      'name': ?name?.trim(),
      'color': ?colorHex,
    };
    if (values.isEmpty) {
      return;
    }
    final List<int> affected = notes == null
        ? const <int>[]
        : (await _db.query(
            'note_tags',
            columns: <String>['note_id'],
            where: 'tag_id = ?',
            whereArgs: <Object?>[id],
          )).map((Map<String, Object?> row) => row['note_id'] as int).toList();
    await _db.update('tags', values, where: 'id = ?', whereArgs: <Object?>[id]);
    for (final int noteId in affected) {
      await notes!.refreshSearchIndex(noteId);
    }
  }

  /// Deletes a tag and its links; notes are never deleted (F-037).
  Future<void> delete(int id, {NotesDao? notes}) async {
    final List<int> affected = notes == null
        ? const <int>[]
        : (await _db.query(
            'note_tags',
            columns: <String>['note_id'],
            where: 'tag_id = ?',
            whereArgs: <Object?>[id],
          )).map((Map<String, Object?> row) => row['note_id'] as int).toList();
    await _db.transaction((Transaction txn) async {
      await txn.delete(
        'note_tags',
        where: 'tag_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete('tags', where: 'id = ?', whereArgs: <Object?>[id]);
    });
    for (final int noteId in affected) {
      await notes!.refreshSearchIndex(noteId);
    }
  }

  Future<void> reorder(List<int> orderedIds) async {
    await _db.transaction((Transaction txn) async {
      for (final (int index, int id) in orderedIds.indexed) {
        await txn.update(
          'tags',
          <String, Object?>{'sort_order': index.toDouble()},
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }
}
