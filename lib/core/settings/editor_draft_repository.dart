import 'dart:convert';

import '../database/daos/settings_dao.dart';
import '../database/models.dart';

/// A recoverable editor state saved before the first database write.
///
/// Autosave normally creates/updates the note row within a second, so this is
/// a crash-safety net for the brief new-note window (F-028).
class EditorDraft {
  const EditorDraft({
    required this.title,
    required this.contentDelta,
    required this.noteType,
    required this.savedAt,
    this.noteId,
    this.categoryId,
  });

  factory EditorDraft.fromJson(Map<String, Object?> json) {
    return EditorDraft(
      title: json['title'] as String? ?? '',
      contentDelta: json['content_delta'] as String? ?? '[]',
      noteType: NoteType.fromStorage(json['note_type'] as String?),
      savedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['saved_at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
      noteId: (json['note_id'] as num?)?.toInt(),
      categoryId: (json['category_id'] as num?)?.toInt(),
    );
  }

  final String title;
  final String contentDelta;
  final NoteType noteType;
  final DateTime savedAt;
  final int? noteId;
  final int? categoryId;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'title': title,
      'content_delta': contentDelta,
      'note_type': noteType.storage,
      'saved_at': savedAt.toUtc().millisecondsSinceEpoch,
      'note_id': noteId,
      'category_id': categoryId,
    };
  }
}

/// Reads and writes the single active editor draft.
class EditorDraftRepository {
  EditorDraftRepository(this._dao);

  final SettingsDao _dao;

  static const String key = 'editor_draft';

  Future<EditorDraft?> load() async {
    final String? raw = await _dao.getRaw(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      return EditorDraft.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  Future<void> save(EditorDraft draft) async {
    await _dao.setRaw(key, jsonEncode(draft.toJson()));
  }

  Future<void> clear() async {
    await _dao.setRaw(key, 'null');
  }
}
