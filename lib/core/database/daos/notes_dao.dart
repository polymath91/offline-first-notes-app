import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import '../note_document_codec.dart';

/// Collections exposed by the home shell and tag/category views.
enum NoteCollection { all, pinned, favorites, archive, trash, category, tag }

/// A list query for the home surface.
@immutable
class NoteQuery {
  const NoteQuery({
    this.collection = NoteCollection.all,
    this.categoryId,
    this.tagId,
    this.sort = NoteSort.updated,
    this.ascending = false,
    this.offset = 0,
  });

  final NoteCollection collection;
  final int? categoryId;
  final int? tagId;
  final NoteSort sort;
  final bool ascending;
  final int offset;
}

/// Read/write access to notes, checklists, versions, and search.
///
/// Notes are stored as Quill Delta JSON; [NoteDocumentCodec] is the single
/// source of truth for every derived representation.
class NotesDao {
  NotesDao(this._db, {required this.fts5Enabled});

  final Database _db;
  final bool fts5Enabled;

  static const String _tagSubquery =
      '(SELECT GROUP_CONCAT(t.name, char(31)) FROM tags t '
      'JOIN note_tags nt ON nt.tag_id = t.id WHERE nt.note_id = n.id) '
      'AS tag_names';

  static const String _projection =
      '''
SELECT n.*, c.name AS category_name, c.color AS category_color,
  $_tagSubquery
FROM notes n
LEFT JOIN categories c ON c.id = n.category_id
''';

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  Future<List<NoteSummary>> list(NoteQuery query, {int limit = 100}) async {
    final ({String where, List<Object?> args}) filter = _filter(query);
    final String order = _order(query);
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE ${filter.where} ORDER BY $order LIMIT ? OFFSET ?',
      <Object?>[...filter.args, limit, query.offset],
    );
    return rows.map(NoteSummary.fromRow).toList(growable: false);
  }

  Future<Note?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE n.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return Note.fromRow(rows.first, tags: await tagsForNote(id));
  }

  Future<Note?> byUuid(String uuid) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE n.uuid = ? LIMIT 1',
      <Object?>[uuid],
    );
    if (rows.isEmpty) {
      return null;
    }
    final int id = rows.first['id'] as int;
    return Note.fromRow(rows.first, tags: await tagsForNote(id));
  }

  Future<List<Tag>> tagsForNote(int noteId) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '''
SELECT t.* FROM tags t
JOIN note_tags nt ON nt.tag_id = t.id
WHERE nt.note_id = ?
ORDER BY t.sort_order ASC, t.name COLLATE NOCASE ASC
''',
      <Object?>[noteId],
    );
    return rows.map(Tag.fromRow).toList(growable: false);
  }

  Future<Map<NoteCollection, int>> collectionCounts() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
SELECT
  SUM(CASE WHEN deleted_at IS NULL AND archived = 0 THEN 1 ELSE 0 END) AS active,
  SUM(CASE WHEN deleted_at IS NULL AND archived = 0 AND pinned = 1 THEN 1 ELSE 0 END) AS pinned,
  SUM(CASE WHEN deleted_at IS NULL AND archived = 0 AND favorite = 1 THEN 1 ELSE 0 END) AS favorites,
  SUM(CASE WHEN deleted_at IS NULL AND archived = 1 THEN 1 ELSE 0 END) AS archived,
  SUM(CASE WHEN deleted_at IS NOT NULL THEN 1 ELSE 0 END) AS trash
FROM notes
''');
    final Map<String, Object?> row = rows.isEmpty
        ? const <String, Object?>{}
        : rows.first;
    int read(String key) => (row[key] as num?)?.toInt() ?? 0;
    return <NoteCollection, int>{
      NoteCollection.all: read('active'),
      NoteCollection.pinned: read('pinned'),
      NoteCollection.favorites: read('favorites'),
      NoteCollection.archive: read('archived'),
      NoteCollection.trash: read('trash'),
    };
  }

  Future<List<NoteSummary>> search(SearchRequest request) async {
    final List<String> conditions = <String>[];
    final List<Object?> args = <Object?>[];

    switch (request.scope) {
      case SearchScope.active:
        conditions.add('n.deleted_at IS NULL AND n.archived = 0');
        break;
      case SearchScope.archived:
        conditions.add('n.deleted_at IS NULL AND n.archived = 1');
        break;
      case SearchScope.trash:
        conditions.add('n.deleted_at IS NOT NULL');
        break;
      case SearchScope.all:
        break;
    }
    if (request.noteType != null) {
      conditions.add('n.note_type = ?');
      args.add(request.noteType!.storage);
    }
    if (request.categoryId != null) {
      conditions.add('n.category_id = ?');
      args.add(request.categoryId);
    }
    if (request.tagId != null) {
      conditions.add(
        'EXISTS (SELECT 1 FROM note_tags nt '
        'WHERE nt.note_id = n.id AND nt.tag_id = ?)',
      );
      args.add(request.tagId);
    }
    if (request.hasAttachments != null) {
      conditions.add(
        request.hasAttachments!
            ? 'n.has_attachments = 1'
            : 'n.has_attachments = 0',
      );
    }
    if (request.locked != null) {
      conditions.add(request.locked! ? 'n.locked = 1' : 'n.locked = 0');
    }
    if (request.hasColor != null) {
      conditions.add(
        request.hasColor!
            ? '(n.sticky_color IS NOT NULL OR n.background_id IS NOT NULL)'
            : '(n.sticky_color IS NULL AND n.background_id IS NULL)',
      );
    }
    if (request.backgroundId != null) {
      conditions.add('n.background_id = ?');
      args.add(request.backgroundId);
    }
    if (request.stickyColor != null) {
      conditions.add('n.sticky_color = ?');
      args.add(request.stickyColor);
    }

    final String? match = _buildFtsQuery(request.text);
    if (match != null) {
      final List<String> all = <String>['notes_fts MATCH ?', ...conditions];
      final List<Object?> allArgs = <Object?>[match, ...args];
      if (fts5Enabled) {
        final List<Map<String, Object?>> rows = await _db.rawQuery(
          '''
SELECT n.*, c.name AS category_name, c.color AS category_color,
  $_tagSubquery
FROM notes_fts
JOIN notes n ON n.id = notes_fts.rowid
LEFT JOIN categories c ON c.id = n.category_id
WHERE ${all.join(' AND ')}
ORDER BY bm25(notes_fts), n.updated_at DESC
LIMIT ?
''',
          <Object?>[...allArgs, request.limit],
        );
        return rows.map(NoteSummary.fromRow).toList(growable: false);
      }
      final String like = '%${request.text.trim()}%';
      final String where = <String>[
        '(n.title LIKE ? OR n.plain_text LIKE ?)',
        ...conditions,
      ].join(' AND ');
      final List<Map<String, Object?>> rows = await _db.rawQuery(
        '$_projection WHERE $where ORDER BY n.updated_at DESC LIMIT ?',
        <Object?>[like, like, ...args, request.limit],
      );
      return rows.map(NoteSummary.fromRow).toList(growable: false);
    }

    if (conditions.isEmpty) {
      return list(const NoteQuery(), limit: request.limit);
    }

    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE ${conditions.join(' AND ')} '
      'ORDER BY n.updated_at DESC LIMIT ?',
      <Object?>[...args, request.limit],
    );
    return rows.map(NoteSummary.fromRow).toList(growable: false);
  }

  /// Note counts grouped by local calendar day for the month/week grid (S-35).
  ///
  /// Counts follow the note's creation date so the calendar is stable even when
  /// a note is edited later. Archived and trashed notes are excluded.
  Future<Map<DateTime, int>> calendarCounts(
    DateTime firstDay,
    DateTime lastDayExclusive,
  ) async {
    final DateTime start = DateTime(
      firstDay.year,
      firstDay.month,
      firstDay.day,
    );
    final DateTime end = DateTime(
      lastDayExclusive.year,
      lastDayExclusive.month,
      lastDayExclusive.day,
    );
    final List<Map<String, Object?>> rows = await _db.query(
      'notes',
      columns: <String>['created_at'],
      where:
          'deleted_at IS NULL AND archived = 0 AND created_at >= ? '
          'AND created_at < ?',
      whereArgs: <Object?>[
        start.toUtc().millisecondsSinceEpoch,
        end.toUtc().millisecondsSinceEpoch,
      ],
    );
    final Map<DateTime, int> counts = <DateTime, int>{};
    for (final Map<String, Object?> row in rows) {
      final int millis = (row['created_at'] as num?)?.toInt() ?? 0;
      final DateTime local = DateTime.fromMillisecondsSinceEpoch(
        millis,
        isUtc: true,
      ).toLocal();
      final DateTime day = DateTime(local.year, local.month, local.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  /// Notes created on a selected local calendar day (S-35).
  Future<List<NoteSummary>> notesForDay(DateTime day) async {
    final DateTime start = DateTime(day.year, day.month, day.day);
    final DateTime end = start.add(const Duration(days: 1));
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_projection WHERE n.deleted_at IS NULL AND n.archived = 0 '
      'AND n.created_at >= ? AND n.created_at < ? '
      'ORDER BY n.created_at DESC',
      <Object?>[
        start.toUtc().millisecondsSinceEpoch,
        end.toUtc().millisecondsSinceEpoch,
      ],
    );
    return rows.map(NoteSummary.fromRow).toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<int> create(NewNote note, {String? uuid}) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final int createdAt = note.createdAt?.toUtc().millisecondsSinceEpoch ?? now;
    final String plainText = note.plainText.isEmpty
        ? NoteDocumentCodec.plainText(note.contentDelta)
        : note.plainText;
    double sortOrder = note.sortOrder ?? 0;
    if (note.sortOrder == null) {
      final List<Map<String, Object?>> rows = await _db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), 0) + 1 AS next FROM notes',
      );
      sortOrder = (rows.first['next'] as num?)?.toDouble() ?? 1;
    }
    final int id = await _db.insert('notes', <String, Object?>{
      'uuid': uuid ?? const Uuid().v4(),
      'title': note.title,
      'content_delta': note.contentDelta,
      'content_html': NoteDocumentCodec.html(note.contentDelta),
      'plain_text': plainText,
      'note_type': note.noteType.storage,
      'category_id': note.categoryId,
      'pinned': note.pinned ? 1 : 0,
      'pin_time': note.pinned ? now : null,
      'favorite': note.favorite ? 1 : 0,
      'archived': 0,
      'word_count': NoteDocumentCodec.wordCount(note.contentDelta),
      'has_checklist':
          note.noteType.isChecklist ||
              NoteDocumentCodec.checklistItems(note.contentDelta).isNotEmpty
          ? 1
          : 0,
      'has_attachments': 0,
      'font_key': note.fontKey,
      'font_size': note.fontSize,
      'line_height': note.lineHeight,
      'text_align': note.textAlign,
      'background_id': note.backgroundId,
      'custom_background_id': note.customBackgroundId,
      'sticky_color': note.stickyColor,
      'created_at': createdAt,
      'updated_at': now,
      'user_modified_at': now,
      'system_modified_at': now,
      'created_from': note.createdFrom,
      'platform_source': note.platformSource,
      'app_version': '1.0.0',
      'sort_order': sortOrder,
    });
    await _syncChecklistItems(id, note.contentDelta, note.noteType);
    await refreshSearchIndex(id);
    return id;
  }

  /// Updates editable content and keeps all derived columns in sync.
  Future<void> updateContent(
    int id, {
    required String title,
    required String contentDelta,
    required NoteType noteType,
    bool snapshot = true,
    String reason = 'edit',
  }) async {
    final Note? existing = await byId(id);
    if (existing == null) {
      return;
    }
    final String plainText = NoteDocumentCodec.plainText(contentDelta);
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final bool hasChecklist =
        noteType.isChecklist ||
        NoteDocumentCodec.checklistItems(contentDelta).isNotEmpty;
    await _db.update(
      'notes',
      <String, Object?>{
        'title': title,
        'content_delta': contentDelta,
        'content_html': NoteDocumentCodec.html(contentDelta),
        'plain_text': plainText,
        'note_type': noteType.storage,
        'word_count': NoteDocumentCodec.wordCount(contentDelta),
        'has_checklist': hasChecklist ? 1 : 0,
        'updated_at': now,
        'user_modified_at': now,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await _syncChecklistItems(id, contentDelta, noteType);
    if (snapshot && _shouldSnapshot(existing, now)) {
      await _insertVersion(id, existing, reason);
    }
    await refreshSearchIndex(id);
  }

  Future<void> setPinned(int id, bool pinned) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.update(
      'notes',
      <String, Object?>{
        'pinned': pinned ? 1 : 0,
        'pin_time': pinned ? now : null,
        'user_modified_at': now,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setFavorite(int id, bool favorite) async {
    await _db.update(
      'notes',
      <String, Object?>{'favorite': favorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setLocked(int id, bool locked) async {
    await _db.update(
      'notes',
      <String, Object?>{'locked': locked ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await refreshSearchIndex(id);
  }

  Future<void> setArchived(Iterable<int> ids, bool archived) async {
    final List<int> list = ids.toList(growable: false);
    if (list.isEmpty) {
      return;
    }
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.transaction((Transaction txn) async {
      for (final int id in list) {
        await txn.update(
          'notes',
          <String, Object?>{
            'archived': archived ? 1 : 0,
            'archived_at': archived ? now : null,
            if (archived) 'pinned': 0,
            if (archived) 'pin_time': null,
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }

  Future<void> setCategory(int id, int? categoryId) async {
    await _db.update(
      'notes',
      <String, Object?>{'category_id': categoryId},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await refreshSearchIndex(id);
  }

  /// Persists per-note typography and paper choices (F-004..F-006, F-021).
  Future<void> updatePresentation(
    int id, {
    String? fontKey,
    double? fontSize,
    double? lineHeight,
    int? textAlign,
    int? backgroundId,
    int? customBackgroundId,
    String? stickyColor,
    bool clearBackground = false,
    bool clearCustomBackground = false,
    bool clearStickyColor = false,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.update(
      'notes',
      <String, Object?>{
        'font_key': ?fontKey,
        'font_size': ?fontSize,
        'line_height': ?lineHeight,
        'text_align': ?textAlign,
        'background_id': ?backgroundId,
        'custom_background_id': ?customBackgroundId,
        'sticky_color': ?stickyColor,
        if (clearBackground) 'background_id': null,
        if (clearCustomBackground) 'custom_background_id': null,
        if (clearStickyColor) 'sticky_color': null,
        'updated_at': now,
        'user_modified_at': now,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setTags(int noteId, Iterable<int> tagIds) async {
    final List<int> unique = tagIds.toSet().toList(growable: false);
    await _db.transaction((Transaction txn) async {
      await txn.delete(
        'note_tags',
        where: 'note_id = ?',
        whereArgs: <Object?>[noteId],
      );
      for (final int tagId in unique) {
        await txn.insert('note_tags', <String, Object?>{
          'note_id': noteId,
          'tag_id': tagId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
    await refreshSearchIndex(noteId);
  }

  Future<void> trash(Iterable<int> ids) async {
    final List<int> list = ids.toList(growable: false);
    if (list.isEmpty) {
      return;
    }
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.transaction((Transaction txn) async {
      for (final int id in list) {
        await txn.update(
          'notes',
          <String, Object?>{
            'deleted_at': now,
            'archived': 0,
            'archived_at': null,
            'pinned': 0,
            'pin_time': null,
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }

  Future<void> restore(Iterable<int> ids) async {
    final List<int> list = ids.toList(growable: false);
    if (list.isEmpty) {
      return;
    }
    await _db.transaction((Transaction txn) async {
      for (final int id in list) {
        await txn.update(
          'notes',
          <String, Object?>{'deleted_at': null},
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }

  Future<void> deleteForever(Iterable<int> ids) async {
    final List<int> list = ids.toList(growable: false);
    if (list.isEmpty) {
      return;
    }
    await _db.transaction((Transaction txn) async {
      for (final int id in list) {
        await txn.delete('notes', where: 'id = ?', whereArgs: <Object?>[id]);
      }
    });
  }

  Future<int> emptyTrash() {
    return _db.delete('notes', where: 'deleted_at IS NOT NULL');
  }

  /// Soft-deleted notes are removed permanently after 30 days.
  Future<int> purgeExpiredTrash({int retentionDays = 30}) async {
    final int cutoff = DateTime.now()
        .toUtc()
        .subtract(Duration(days: retentionDays))
        .millisecondsSinceEpoch;
    final List<Map<String, Object?>> expired = await _db.query(
      'notes',
      columns: <String>['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at < ?',
      whereArgs: <Object?>[cutoff],
    );
    if (expired.isEmpty) {
      return 0;
    }
    final List<int> ids = expired
        .map((Map<String, Object?> row) => row['id'] as int)
        .toList(growable: false);
    await deleteForever(ids);
    return ids.length;
  }

  Future<int> duplicate(int id) async {
    final Note? source = await byId(id);
    if (source == null) {
      throw StateError('Note $id no longer exists');
    }
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final List<Map<String, Object?>> maxRows = await _db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), 0) + 1 AS next FROM notes',
    );
    final double sortOrder = (maxRows.first['next'] as num?)?.toDouble() ?? 1;
    final String baseTitle = source.title.trim().isEmpty
        ? 'Untitled note'
        : source.title;
    final int copyId = await _db.insert('notes', <String, Object?>{
      'uuid': const Uuid().v4(),
      'title': '$baseTitle (copy)',
      'title_delta': source.titleDelta,
      'content_delta': source.contentDelta,
      'content_html': source.contentHtml,
      'content_version': source.contentVersion,
      'plain_text': source.plainText,
      'note_type': source.noteType,
      'category_id': source.categoryId,
      'pinned': 0,
      'favorite': source.favorite ? 1 : 0,
      'archived': 0,
      'word_count': source.wordCount,
      'has_checklist': source.hasChecklist ? 1 : 0,
      'has_attachments': source.hasAttachments ? 1 : 0,
      'created_at': now,
      'updated_at': now,
      'user_modified_at': now,
      'system_modified_at': now,
      'created_from': 'duplicate',
      'platform_source': source.platformSource,
      'app_version': '1.0.0',
      'sort_order': sortOrder,
    });
    for (final Tag tag in source.tags) {
      await _db.insert('note_tags', <String, Object?>{
        'note_id': copyId,
        'tag_id': tag.id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    final List<Attachment> attachments = await attachmentsForNote(id);
    for (final Attachment attachment in attachments) {
      await _db.insert('attachments', <String, Object?>{
        'uuid': const Uuid().v4(),
        'note_id': copyId,
        'kind': attachment.kind,
        'uri': attachment.localPath,
        'local_path': attachment.localPath,
        'name': attachment.name,
        'mime_type': attachment.mimeType,
        'byte_size': attachment.byteSize,
        'duration_ms': attachment.durationMs,
        'width': attachment.width,
        'height': attachment.height,
        'sort_order': attachment.createdAt.millisecondsSinceEpoch,
        'created_at': now,
      });
    }
    await _syncChecklistItems(copyId, source.contentDelta, source.type);
    await refreshSearchIndex(copyId);
    return copyId;
  }

  Future<void> reorder(List<int> orderedIds) async {
    await _db.transaction((Transaction txn) async {
      for (final (int index, int id) in orderedIds.indexed) {
        await txn.update(
          'notes',
          <String, Object?>{'sort_order': index.toDouble()},
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Checklist mirror
  // ---------------------------------------------------------------------------

  Future<List<ChecklistItem>> checklistItems(int noteId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'checklist_items',
      where: 'note_id = ?',
      whereArgs: <Object?>[noteId],
      orderBy: 'item_index ASC',
    );
    return rows.map(ChecklistItem.fromRow).toList(growable: false);
  }

  /// Toggles a checklist row and rewrites the canonical Delta so the reader
  /// and editor never disagree (S-11, F-007).
  Future<void> setChecklistItemChecked(
    int noteId,
    int index,
    bool checked,
  ) async {
    final Note? note = await byId(noteId);
    if (note == null) {
      return;
    }
    final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
      note.contentDelta,
      fallbackToLines: true,
    );
    if (index < 0 || index >= items.length) {
      return;
    }
    items[index] = items[index].copyWith(checked: checked);
    final String delta = NoteDocumentCodec.checklistDelta(items);
    await updateContent(
      noteId,
      title: note.title,
      contentDelta: delta,
      noteType: NoteType.checklist,
      snapshot: false,
    );
  }

  Future<void> _syncChecklistItems(
    int noteId,
    String delta,
    NoteType type,
  ) async {
    await _db.delete(
      'checklist_items',
      where: 'note_id = ?',
      whereArgs: <Object?>[noteId],
    );
    final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
      delta,
      fallbackToLines: type.isChecklist,
    );
    if (items.isEmpty) {
      return;
    }
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    for (final (int index, ChecklistItem item) in items.indexed) {
      await _db.insert('checklist_items', <String, Object?>{
        'note_id': noteId,
        'item_index': index,
        'text': item.text,
        'checked': item.checked ? 1 : 0,
        'updated_at': now,
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Version history
  // ---------------------------------------------------------------------------

  Future<List<NoteVersion>> versions(int noteId, {int limit = 50}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'note_versions',
      where: 'note_id = ?',
      whereArgs: <Object?>[noteId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(NoteVersion.fromRow).toList(growable: false);
  }

  Future<void> snapshotVersion(int noteId, {String reason = 'manual'}) async {
    final Note? note = await byId(noteId);
    if (note == null) {
      return;
    }
    await _insertVersion(noteId, note, reason);
  }

  Future<void> restoreVersion(int noteId, int versionId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'note_versions',
      where: 'id = ? AND note_id = ?',
      whereArgs: <Object?>[versionId, noteId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }
    final NoteVersion version = NoteVersion.fromRow(rows.first);
    final Note? current = await byId(noteId);
    if (current != null) {
      await _insertVersion(noteId, current, 'before_restore');
    }
    await updateContent(
      noteId,
      title: version.title,
      contentDelta: version.contentDelta,
      noteType: current?.type ?? NoteType.rich,
      snapshot: false,
    );
  }

  Future<void> _insertVersion(int noteId, Note note, String reason) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.insert('note_versions', <String, Object?>{
      'note_id': noteId,
      'title': note.title,
      'content_delta': note.contentDelta,
      'plain_text': note.plainText,
      'created_at': now,
      'reason': reason,
      'device_id': 'local',
    });
    await _trimVersions(noteId);
  }

  bool _shouldSnapshot(Note existing, int now) {
    if (existing.contentDelta.trim().isEmpty ||
        existing.contentDelta == '[]' ||
        existing.contentDelta == '[{"insert":"\\n"}]') {
      return false;
    }
    return existing.updatedAt.millisecondsSinceEpoch <
        now - const Duration(minutes: 2).inMilliseconds;
  }

  Future<void> _trimVersions(int noteId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'note_versions',
      columns: <String>['id'],
      where: 'note_id = ?',
      whereArgs: <Object?>[noteId],
      orderBy: 'created_at DESC',
    );
    if (rows.length <= 50) {
      return;
    }
    final Iterable<int> stale = rows
        .skip(50)
        .map((Map<String, Object?> row) => row['id'] as int);
    for (final int id in stale) {
      await _db.delete(
        'note_versions',
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Attachments (share intake and Phase 3 hand-off)
  // ---------------------------------------------------------------------------

  Future<int> addAttachment({
    required int noteId,
    required String kind,
    required String localPath,
    String? name,
    String? mimeType,
    int? byteSize,
    int? width,
    int? height,
    int? durationMs,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final int id = await _db.insert('attachments', <String, Object?>{
      'uuid': const Uuid().v4(),
      'note_id': noteId,
      'kind': kind,
      'uri': localPath,
      'local_path': localPath,
      'name': name,
      'mime_type': mimeType,
      'byte_size': byteSize,
      'width': width,
      'height': height,
      'duration_ms': durationMs,
      'sort_order': now,
      'created_at': now,
    });
    await _db.update(
      'notes',
      <String, Object?>{'has_attachments': 1},
      where: 'id = ?',
      whereArgs: <Object?>[noteId],
    );
    return id;
  }

  Future<List<Attachment>> attachmentsForNote(int noteId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'attachments',
      where: 'note_id = ? AND deleted_at IS NULL',
      whereArgs: <Object?>[noteId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Attachment.fromRow).toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Search index
  // ---------------------------------------------------------------------------

  /// Rebuilds the search row for a note after tags/category/content edits.
  Future<void> refreshSearchIndex(int noteId) async {
    final List<Map<String, Object?>> notes = await _db.query(
      'notes',
      columns: <String>['id', 'title', 'plain_text', 'locked', 'category_id'],
      where: 'id = ?',
      whereArgs: <Object?>[noteId],
      limit: 1,
    );
    if (notes.isEmpty) {
      return;
    }
    final Map<String, Object?> note = notes.first;

    final List<Map<String, Object?>> tagRows = await _db.rawQuery(
      '''
SELECT t.name FROM tags t
JOIN note_tags nt ON nt.tag_id = t.id
WHERE nt.note_id = ?
ORDER BY t.name COLLATE NOCASE ASC
''',
      <Object?>[noteId],
    );
    final String tags = tagRows
        .map((Map<String, Object?> row) => row['name'] as String? ?? '')
        .where((String name) => name.isNotEmpty)
        .join(' ');

    String category = '';
    final int? categoryId = note['category_id'] as int?;
    if (categoryId != null) {
      final List<Map<String, Object?>> categoryRows = await _db.query(
        'categories',
        columns: <String>['name'],
        where: 'id = ?',
        whereArgs: <Object?>[categoryId],
        limit: 1,
      );
      if (categoryRows.isNotEmpty) {
        category = categoryRows.first['name'] as String? ?? '';
      }
    }

    final bool locked = (note['locked'] as num?)?.toInt() == 1;
    final String title = note['title'] as String? ?? '';
    final String body = locked ? '' : (note['plain_text'] as String? ?? '');

    if (fts5Enabled) {
      await _db.delete(
        'notes_fts',
        where: 'rowid = ?',
        whereArgs: <Object?>[noteId],
      );
      await _db.rawInsert(
        'INSERT INTO notes_fts(rowid, title, body, tags, category) '
        'VALUES(?, ?, ?, ?, ?)',
        <Object?>[noteId, title, body, tags, category],
      );
    } else {
      await _db.insert('notes_fts_plain', <String, Object?>{
        'rowid': noteId,
        'title': title,
        'body': body,
        'tags': tags,
        'category': category,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // ---------------------------------------------------------------------------
  // Query helpers
  // ---------------------------------------------------------------------------

  ({String where, List<Object?> args}) _filter(NoteQuery query) {
    switch (query.collection) {
      case NoteCollection.all:
        return (
          where: 'n.deleted_at IS NULL AND n.archived = 0',
          args: const [],
        );
      case NoteCollection.pinned:
        return (
          where: 'n.deleted_at IS NULL AND n.archived = 0 AND n.pinned = 1',
          args: const <Object?>[],
        );
      case NoteCollection.favorites:
        return (
          where: 'n.deleted_at IS NULL AND n.archived = 0 AND n.favorite = 1',
          args: const <Object?>[],
        );
      case NoteCollection.archive:
        return (
          where: 'n.deleted_at IS NULL AND n.archived = 1',
          args: const [],
        );
      case NoteCollection.trash:
        return (where: 'n.deleted_at IS NOT NULL', args: const <Object?>[]);
      case NoteCollection.category:
        return (
          where:
              'n.deleted_at IS NULL AND n.archived = 0 AND n.category_id = ?',
          args: <Object?>[query.categoryId ?? -1],
        );
      case NoteCollection.tag:
        return (
          where:
              'n.deleted_at IS NULL AND n.archived = 0 AND EXISTS ('
              'SELECT 1 FROM note_tags nt WHERE nt.note_id = n.id AND nt.tag_id = ?)',
          args: <Object?>[query.tagId ?? -1],
        );
    }
  }

  String _order(NoteQuery query) {
    final String direction = query.ascending ? 'ASC' : 'DESC';
    if (query.sort == NoteSort.custom) {
      return 'n.sort_order $direction, n.updated_at DESC';
    }
    final String order = switch (query.sort) {
      NoteSort.updated => 'n.updated_at $direction',
      NoteSort.created => 'n.created_at $direction',
      NoteSort.titleAsc =>
        'LOWER(COALESCE(NULLIF(TRIM(n.title), \'\'), '
            '\'untitled note\')) ASC',
      NoteSort.titleDesc =>
        'LOWER(COALESCE(NULLIF(TRIM(n.title), \'\'), '
            '\'untitled note\')) DESC',
      NoteSort.custom => 'n.sort_order ${query.ascending ? 'ASC' : 'DESC'}',
    };
    if (query.collection == NoteCollection.trash &&
        query.sort == NoteSort.updated) {
      return 'n.deleted_at $direction';
    }
    if (query.collection == NoteCollection.archive &&
        query.sort == NoteSort.updated) {
      return 'n.archived_at $direction, n.updated_at DESC';
    }
    return 'n.pinned DESC, COALESCE(n.pin_time, 0) DESC, $order';
  }

  static String? _buildFtsQuery(String raw) {
    final Iterable<String> tokens = raw
        .split(RegExp(r'\s+'))
        .map(
          (String token) => token.replaceAll(RegExp(r'["*^:(){}\[\]+\-]'), ''),
        )
        .where((String token) => token.isNotEmpty)
        .take(8);
    if (tokens.isEmpty) {
      return null;
    }
    return tokens.map((String token) => '"$token"*').join(' ');
  }
}

/// Small helper used by the category manager when text contains the reserved
/// tag separator from an imported export.
String normaliseTagName(String value) {
  return value.replaceAll(kTagSeparator, ' ').trim();
}
