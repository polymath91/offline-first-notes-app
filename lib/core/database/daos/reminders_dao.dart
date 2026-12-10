import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';

/// Read/write access to note reminders (S-09, S-36, S-37).
///
/// Reminder rows join their note so lists can show a title without a second
/// round trip. [Reminder.triggerAt] is always UTC in storage.
class RemindersDao {
  RemindersDao(this._db);

  final Database _db;

  static const String _projection = '''
SELECT r.*, n.title AS note_title, n.uuid AS note_uuid
FROM reminders r
JOIN notes n ON n.id = r.note_id
''';

  Future<List<Reminder>> all() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection ORDER BY r.trigger_at ASC, r.id ASC',
    );
    return rows.map(Reminder.fromRow).toList(growable: false);
  }

  Future<List<Reminder>> forNote(int noteId) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE r.note_id = ? ORDER BY r.trigger_at ASC',
      <Object?>[noteId],
    );
    return rows.map(Reminder.fromRow).toList(growable: false);
  }

  Future<Reminder?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE r.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return Reminder.fromRow(rows.first);
  }

  Future<int> create({
    required int noteId,
    required DateTime triggerAt,
    required ReminderRepeat repeat,
    required int snoozeMinutes,
    String? timezoneName,
    String? ringtoneUri,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final int id = await _db.insert('reminders', <String, Object?>{
      'uuid': const Uuid().v4(),
      'note_id': noteId,
      'trigger_at': triggerAt.toUtc().millisecondsSinceEpoch,
      'timezone': timezoneName,
      'repeat_rule': repeat.storage,
      'ringtone_uri': ringtoneUri,
      'snooze_minutes': snoozeMinutes,
      'enabled': 1,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<void> update(
    int id, {
    required DateTime triggerAt,
    required ReminderRepeat repeat,
    required int snoozeMinutes,
    String? timezoneName,
    String? ringtoneUri,
    required bool enabled,
  }) async {
    await _db.update(
      'reminders',
      <String, Object?>{
        'trigger_at': triggerAt.toUtc().millisecondsSinceEpoch,
        'timezone': timezoneName,
        'repeat_rule': repeat.storage,
        'ringtone_uri': ringtoneUri,
        'snooze_minutes': snoozeMinutes,
        'enabled': enabled ? 1 : 0,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> delete(int id) async {
    await _db.delete('reminders', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> setEnabled(int id, bool enabled) async {
    await _db.update(
      'reminders',
      <String, Object?>{
        'enabled': enabled ? 1 : 0,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setTriggerAt(int id, DateTime triggerAt) async {
    await _db.update(
      'reminders',
      <String, Object?>{
        'trigger_at': triggerAt.toUtc().millisecondsSinceEpoch,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setSnoozeMinutes(int id, int minutes) async {
    await _db.update(
      'reminders',
      <String, Object?>{
        'snooze_minutes': minutes,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> markFired(int id, {DateTime? nextTriggerAt}) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.update(
      'reminders',
      <String, Object?>{
        'last_fired_at': now,
        'updated_at': now,
        if (nextTriggerAt == null) 'enabled': 0,
        if (nextTriggerAt != null)
          'trigger_at': nextTriggerAt.toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> markDone(int id) => markFired(id);

  Future<void> deleteForNote(int noteId) async {
    await _db.delete(
      'reminders',
      where: 'note_id = ?',
      whereArgs: <Object?>[noteId],
    );
  }
}
