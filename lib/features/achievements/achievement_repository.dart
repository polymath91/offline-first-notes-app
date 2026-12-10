import 'package:sqflite/sqflite.dart';

import 'achievement_models.dart';

/// Computes achievements and stats directly from the local database.
///
/// Nothing here leaves the device. The `app_stats` and `achievements` tables
/// are refreshed on each visit so restored backups and imported notes are
/// reflected without a background worker.
class AchievementRepository {
  AchievementRepository(this._db);

  final Database _db;

  static const Map<String, int> goals = <String, int>{
    'ten_notes': 10,
    'thousand_words': 1000,
    'hundred_days': 100,
    'drawing_artist': 10,
  };

  static const List<String> medalOrder = <String>[
    'ten_notes',
    'thousand_words',
    'hundred_days',
    'drawing_artist',
  ];

  Future<AchievementOverview> load() async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;

    final List<Map<String, Object?>> noteRows = await _db.rawQuery('''
SELECT COUNT(*) AS note_count, COALESCE(SUM(word_count), 0) AS word_count
FROM notes
WHERE deleted_at IS NULL
''');
    final Map<String, Object?> noteRow = noteRows.isEmpty
        ? const <String, Object?>{}
        : noteRows.first;
    final int notes = (noteRow['note_count'] as num?)?.toInt() ?? 0;
    final int words = (noteRow['word_count'] as num?)?.toInt() ?? 0;

    final List<Map<String, Object?>> drawingRows = await _db.rawQuery(
      'SELECT COUNT(*) AS drawing_count FROM drawings',
    );
    final int drawings =
        (drawingRows.first['drawing_count'] as num?)?.toInt() ?? 0;

    final List<Map<String, Object?>> dayRows = await _db.rawQuery('''
SELECT DISTINCT day FROM (
  SELECT date(created_at / 1000, 'unixepoch', 'localtime') AS day
  FROM notes WHERE deleted_at IS NULL
  UNION ALL
  SELECT date(updated_at / 1000, 'unixepoch', 'localtime') AS day
  FROM notes WHERE deleted_at IS NULL
)
WHERE day IS NOT NULL
ORDER BY day DESC
''');
    final List<DateTime> days = <DateTime>[];
    for (final Map<String, Object?> row in dayRows) {
      final String? day = row['day'] as String?;
      if (day == null) {
        continue;
      }
      final DateTime? parsed = DateTime.tryParse(day);
      if (parsed != null) {
        days.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    final int activeDays = days.length;
    final int currentStreak = _currentStreak(days);
    final int longestStreak = _longestStreak(days);

    final int shares = await _stat('shares');
    final int invites = await _stat('invites');

    final Map<String, int> progress = <String, int>{
      'ten_notes': notes,
      'thousand_words': words,
      'hundred_days': activeDays,
      'drawing_artist': drawings,
    };

    for (final MapEntry<String, int> entry in goals.entries) {
      final int value = progress[entry.key] ?? 0;
      await _db.insert('achievements', <String, Object?>{
        'key': entry.key,
        'progress': value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await _db.rawUpdate(
        '''
UPDATE achievements
SET progress = ?,
    unlocked_at = CASE
      WHEN ? >= ? THEN COALESCE(unlocked_at, ?)
      ELSE unlocked_at
    END
WHERE key = ?
''',
        <Object?>[value, value, entry.value, now, entry.key],
      );
    }

    final List<Map<String, Object?>> achievementRows = await _db.query(
      'achievements',
      where: 'key IN (?, ?, ?, ?)',
      whereArgs: medalOrder,
    );
    final Map<String, Map<String, Object?>> byKey =
        <String, Map<String, Object?>>{
          for (final Map<String, Object?> row in achievementRows)
            row['key'] as String: row,
        };

    final List<AchievementMedal> medals = <AchievementMedal>[];
    for (final String key in medalOrder) {
      final Map<String, Object?> row = byKey[key] ?? const <String, Object?>{};
      final int goal = goals[key] ?? 1;
      final int value =
          (row['progress'] as num?)?.toInt() ?? progress[key] ?? 0;
      final int? unlockedMs = (row['unlocked_at'] as num?)?.toInt();
      medals.add(
        AchievementMedal(
          key: key,
          goal: goal,
          progress: value,
          unlockedAt: unlockedMs == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(unlockedMs, isUtc: true),
        ),
      );
    }

    await _setStat('notes_created', notes, now);
    await _setStat('words_written', words, now);
    await _setStat('drawings_created', drawings, now);
    await _setStat('active_days', activeDays, now);
    await _setStat('current_streak', currentStreak, now);
    await _setStat('longest_streak', longestStreak, now);

    return AchievementOverview(
      stats: AchievementStats(
        notes: notes,
        words: words,
        activeDays: activeDays,
        drawings: drawings,
        shares: shares,
        invites: invites,
        currentStreak: currentStreak,
        longestStreak: longestStreak,
      ),
      medals: medals,
    );
  }

  Future<int> recordShare({required bool invite}) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _setStat('shares', await _stat('shares') + 1, now);
    if (invite) {
      final int invites = await _stat('invites') + 1;
      await _setStat('invites', invites, now);
      return invites;
    }
    return _stat('shares');
  }

  Future<String?> installId() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'app_meta',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>['install_id'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  Future<int> _stat(String key) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'app_stats',
      columns: <String>['value_int'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 0;
    }
    return (rows.first['value_int'] as num?)?.toInt() ?? 0;
  }

  Future<void> _setStat(String key, int value, int now) async {
    await _db.insert('app_stats', <String, Object?>{
      'key': key,
      'value_int': value,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static int _currentStreak(List<DateTime> descendingDays) {
    if (descendingDays.isEmpty) {
      return 0;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    DateTime cursor;
    if (_sameDay(descendingDays.first, today)) {
      cursor = today;
    } else if (_sameDay(descendingDays.first, yesterday)) {
      cursor = yesterday;
    } else {
      return 0;
    }
    final Set<DateTime> daySet = descendingDays.toSet();
    int streak = 0;
    while (daySet.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static int _longestStreak(List<DateTime> days) {
    if (days.isEmpty) {
      return 0;
    }
    final List<DateTime> ascending = days.toSet().toList()..sort();
    int best = 1;
    int current = 1;
    for (int i = 1; i < ascending.length; i++) {
      final int gap = ascending[i].difference(ascending[i - 1]).inDays;
      if (gap == 1) {
        current++;
      } else {
        current = 1;
      }
      if (current > best) {
        best = current;
      }
    }
    return best;
  }

  static bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
