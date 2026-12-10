import 'package:sqflite/sqflite.dart';

/// Persistence for configured home-screen widgets and the style catalog.
///
/// The Flutter style catalog is seeded into `widget_styles` on startup so the
/// table mirrors the same always-free presets used by the picker (S-39/S-40).
class WidgetsDao {
  WidgetsDao(this._db);

  final Database _db;

  Future<List<Map<String, Object?>>> listRows() {
    return _db.rawQuery('''
SELECT w.*, n.title AS note_title, n.uuid AS note_uuid,
  c.name AS category_name, c.color AS category_color
FROM app_widgets w
LEFT JOIN notes n ON n.id = w.note_id
LEFT JOIN categories c ON c.id = w.category_id
ORDER BY w.updated_at DESC, w.id DESC
''');
  }

  Future<Map<String, Object?>?> rowById(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '''
SELECT w.*, n.title AS note_title, n.uuid AS note_uuid,
  c.name AS category_name, c.color AS category_color
FROM app_widgets w
LEFT JOIN notes n ON n.id = w.note_id
LEFT JOIN categories c ON c.id = w.category_id
WHERE w.id = ?
LIMIT 1
''',
      <Object?>[id],
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insert({
    required String platformWidgetId,
    required String family,
    required String styleId,
    required String configJson,
    required int createdAt,
    int? noteId,
    int? categoryId,
  }) {
    return _db.insert('app_widgets', <String, Object?>{
      'platform_widget_id': platformWidgetId,
      'family': family,
      'style_id': styleId,
      'note_id': noteId,
      'category_id': categoryId,
      'config_json': configJson,
      'created_at': createdAt,
      'updated_at': createdAt,
    });
  }

  Future<void> update(
    int id, {
    required String styleId,
    required String configJson,
    required int updatedAt,
    int? noteId,
    int? categoryId,
  }) {
    return _db.update(
      'app_widgets',
      <String, Object?>{
        'style_id': styleId,
        'note_id': noteId,
        'category_id': categoryId,
        'config_json': configJson,
        'updated_at': updatedAt,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> delete(int id) {
    return _db.delete('app_widgets', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> syncStyles(List<Map<String, Object?>> styles) async {
    await _db.transaction((Transaction txn) async {
      for (final Map<String, Object?> style in styles) {
        await txn.insert(
          'widget_styles',
          style,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
