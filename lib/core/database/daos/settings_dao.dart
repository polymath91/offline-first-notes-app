import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Key/value settings with JSON-encoded values.
class SettingsDao {
  SettingsDao(this._db);

  final Database _db;

  Future<String?> getRaw(String key) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'settings',
      columns: <String>['value_json'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value_json'] as String?;
  }

  Future<void> remove(String key) async {
    await _db.delete('settings', where: 'key = ?', whereArgs: <Object?>[key]);
  }

  Future<void> setRaw(String key, String valueJson, {int valueType = 0}) async {
    await _db.insert('settings', <String, Object?>{
      'key': key,
      'value_json': valueJson,
      'value_type': valueType,
      'flag': 1,
      'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final String? raw = await getRaw(key);
    if (raw == null) {
      return fallback;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is bool ? decoded : fallback;
    } on FormatException {
      return raw == 'true' || raw == '1';
    }
  }

  Future<void> setBool(String key, bool value) {
    return setRaw(key, jsonEncode(value));
  }

  Future<int> getInt(String key, {int fallback = 0}) async {
    final String? raw = await getRaw(key);
    if (raw == null) {
      return fallback;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is int ? decoded : fallback;
    } on FormatException {
      return int.tryParse(raw) ?? fallback;
    }
  }

  Future<void> setInt(String key, int value) {
    return setRaw(key, jsonEncode(value), valueType: 1);
  }

  Future<String?> getString(String key) async {
    final String? raw = await getRaw(key);
    if (raw == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is String ? decoded : raw;
    } on FormatException {
      return raw;
    }
  }

  Future<void> setString(String key, String value) {
    return setRaw(key, jsonEncode(value));
  }
}
