import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Original sample content for first run (CLONE_PLAN.md Appendix D).
///
/// None of this copy comes from the source APK. The seed is idempotent and is
/// skipped when `app_meta.seed_version` already exists.
abstract final class SeedData {
  static const String seedVersion = '1';

  static Future<void> seed(DatabaseExecutor db) async {
    final List<Map<String, Object?>> existing = await db.query(
      'app_meta',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>['seed_version'],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return;
    }

    final Uuid uuid = Uuid();
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final int hour = Duration.millisecondsPerHour;

    final int personalId = await db.insert('categories', <String, Object?>{
      'uuid': uuid.v4(),
      'name': 'Personal',
      'description': 'Everyday notes, plans, and small reminders.',
      'color': '#149EFE',
      'icon': 'home',
      'sort_order': 0,
      'created_at': now - hour * 72,
      'updated_at': now - hour * 72,
    });
    final int workId = await db.insert('categories', <String, Object?>{
      'uuid': uuid.v4(),
      'name': 'Work',
      'description': 'Projects, meeting notes, and follow-ups.',
      'color': '#36D057',
      'icon': 'briefcase',
      'sort_order': 1,
      'created_at': now - hour * 71,
      'updated_at': now - hour * 71,
    });
    final int ideasId = await db.insert('categories', <String, Object?>{
      'uuid': uuid.v4(),
      'name': 'Ideas',
      'description': 'Half-formed thoughts worth keeping.',
      'color': '#7E51F4',
      'icon': 'spark',
      'sort_order': 2,
      'created_at': now - hour * 70,
      'updated_at': now - hour * 70,
    });

    final int ideasTagId = await db.insert('tags', <String, Object?>{
      'uuid': uuid.v4(),
      'name': 'ideas',
      'color': '#7E51F4',
      'created_at': now - hour * 70,
    });
    final int weekendTagId = await db.insert('tags', <String, Object?>{
      'uuid': uuid.v4(),
      'name': 'weekend',
      'color': '#36D057',
      'created_at': now - hour * 69,
    });

    const String welcomeBody =
        'Capture a thought before it slips away. Organize it when you have a '
        'moment. Find it again whenever you need it.\n\nEverything here stays '
        'on your device unless you choose to back it up.';

    final int welcomeId = await db.insert('notes', <String, Object?>{
      'uuid': uuid.v4(),
      'title': 'A quiet place for what matters',
      'content_delta': _delta(welcomeBody),
      'plain_text': welcomeBody,
      'note_type': 'text',
      'category_id': personalId,
      'pinned': 1,
      'pin_time': now - hour,
      'favorite': 1,
      'word_count': _wordCount(welcomeBody),
      'created_at': now - hour * 48,
      'updated_at': now - hour,
      'user_modified_at': now - hour,
      'system_modified_at': now - hour,
      'created_from': 'app',
      'platform_source': 'seed',
      'app_version': '1.0.0',
      'sort_order': 0,
    });

    const String weekendBody =
        'Water the plants\nPlan meals for the week\nCall family\nTidy the desk';

    final int weekendId = await db.insert('notes', <String, Object?>{
      'uuid': uuid.v4(),
      'title': 'Weekend reset',
      'content_delta': _delta(weekendBody),
      'plain_text': weekendBody,
      'note_type': 'checklist',
      'category_id': personalId,
      'pinned': 0,
      'favorite': 0,
      'has_checklist': 1,
      'word_count': _wordCount(weekendBody),
      'created_at': now - hour * 26,
      'updated_at': now - hour * 4,
      'user_modified_at': now - hour * 4,
      'system_modified_at': now - hour * 4,
      'created_from': 'app',
      'platform_source': 'seed',
      'app_version': '1.0.0',
      'sort_order': 1,
    });

    const String ideasBody =
        'A tiny app for the shape of a day.\n'
        'A field guide to quiet places.\n'
        'Notes that open like folded paper.';

    final int ideasNoteId = await db.insert('notes', <String, Object?>{
      'uuid': uuid.v4(),
      'title': 'Ideas worth keeping',
      'content_delta': _delta(ideasBody),
      'plain_text': ideasBody,
      'note_type': 'rich',
      'category_id': ideasId,
      'pinned': 0,
      'favorite': 0,
      'word_count': _wordCount(ideasBody),
      'created_at': now - hour * 20,
      'updated_at': now - hour * 6,
      'user_modified_at': now - hour * 6,
      'system_modified_at': now - hour * 6,
      'created_from': 'app',
      'platform_source': 'seed',
      'app_version': '1.0.0',
      'sort_order': 2,
    });

    await db.insert('note_tags', <String, Object?>{
      'note_id': weekendId,
      'tag_id': weekendTagId,
    });
    await db.insert('note_tags', <String, Object?>{
      'note_id': ideasNoteId,
      'tag_id': ideasTagId,
    });

    const List<String> checklist = <String>[
      'Water the plants',
      'Plan meals for the week',
      'Call family',
      'Tidy the desk',
    ];
    for (int i = 0; i < checklist.length; i++) {
      await db.insert('checklist_items', <String, Object?>{
        'note_id': weekendId,
        'item_index': i,
        'text': checklist[i],
        'checked': 0,
        'updated_at': now - hour * 4,
      });
    }

    final Map<String, Object?> defaults = <String, Object?>{
      'theme_mode': jsonEncode('system'),
      'onboarding_complete': jsonEncode(false),
      'locale': jsonEncode('system'),
      'notifications_enabled': jsonEncode(true),
      'auto_lock_timeout_minutes': 0,
      'search_history_enabled': jsonEncode(true),
      'last_used_font': jsonEncode('manrope'),
      'last_used_color': jsonEncode('#149EFE'),
    };
    for (final MapEntry<String, Object?> entry in defaults.entries) {
      await db.insert('settings', <String, Object?>{
        'key': entry.key,
        'value_json': entry.value,
        'value_type': entry.value is int ? 1 : 0,
        'flag': 1,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    final Map<String, int> stats = <String, int>{
      'notes_created': 3,
      'words_written': _wordCount('$welcomeBody $weekendBody $ideasBody'),
      'drawings_created': 0,
      'active_days': 1,
      'current_streak': 0,
      'longest_streak': 0,
      'shares': 0,
      'invites': 0,
    };
    for (final MapEntry<String, int> entry in stats.entries) {
      await db.insert('app_stats', <String, Object?>{
        'key': entry.key,
        'value_int': entry.value,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    for (final String key in <String>[
      'first_note',
      'ten_notes',
      'hundred_days',
      'thousand_words',
      'drawing_artist',
    ]) {
      await db.insert('achievements', <String, Object?>{
        'key': key,
        'progress': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    await db.insert('app_meta', <String, Object?>{
      'key': 'install_id',
      'value': uuid.v4(),
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('app_meta', <String, Object?>{
      'key': 'seed_version',
      'value': seedVersion,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Keep the local variable meaningful in debug builds and document that
    // all three sample notes are created above.
    assert(welcomeId > 0 && workId > 0);
  }

  static String _delta(String text) {
    return jsonEncode(<String, Object?>{
      'ops': <Map<String, Object?>>[
        <String, Object?>{'insert': text},
      ],
    });
  }

  static int _wordCount(String text) {
    final Iterable<String> words = text
        .split(RegExp(r'\s+'))
        .where((String word) => word.trim().isNotEmpty);
    return words.length;
  }
}
