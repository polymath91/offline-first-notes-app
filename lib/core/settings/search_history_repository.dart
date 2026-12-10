import 'dart:convert';

import '../database/daos/settings_dao.dart';

/// Persists the last 20 searches (F-043). Entries are user data, never
/// telemetry, and can be cleared at any time.
class SearchHistoryRepository {
  SearchHistoryRepository(this._dao);

  final SettingsDao _dao;

  static const String key = 'search_history';
  static const int maxEntries = 20;

  Future<List<String>> recent() async {
    final String? raw = await _dao.getRaw(key);
    if (raw == null || raw.isEmpty) {
      return const <String>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const <String>[];
      }
      return decoded
          .whereType<String>()
          .where((String value) => value.trim().isNotEmpty)
          .take(maxEntries)
          .toList(growable: false);
    } on FormatException {
      return const <String>[];
    }
  }

  Future<void> add(String query) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final List<String> history = await recent();
    final List<String> next = <String>[
      trimmed,
      ...history.where(
        (String value) => value.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(maxEntries).toList(growable: false);
    await _dao.setRaw(key, jsonEncode(next));
  }

  Future<void> clear() async {
    await _dao.setRaw(key, '[]');
  }
}
