import 'package:sqflite/sqflite.dart';

/// Recently used colors, fonts, emoji, backgrounds, tags, and categories.
class RecentItemsDao {
  RecentItemsDao(this._db);

  final Database _db;

  Future<List<String>> list(String kind, {int limit = 8}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'recent_items',
      columns: <String>['value'],
      where: 'kind = ?',
      whereArgs: <Object?>[kind],
      orderBy: 'last_used_at DESC',
      limit: limit,
    );
    return rows
        .map((Map<String, Object?> row) => row['value'] as String? ?? '')
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> record(String kind, String value) async {
    await _db.transaction<void>((Transaction txn) async {
      await txn.delete(
        'recent_items',
        where: 'kind = ? AND value = ?',
        whereArgs: <Object?>[kind, value],
      );
      await txn.insert('recent_items', <String, Object?>{
        'kind': kind,
        'value': value,
        'last_used_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      });
    });
  }

  Future<void> clear(String kind) async {
    await _db.delete(
      'recent_items',
      where: 'kind = ?',
      whereArgs: <Object?>[kind],
    );
  }
}
