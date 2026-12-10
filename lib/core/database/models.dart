import 'package:flutter/material.dart';

import '../utils/color_hex.dart';

/// Generates the deterministic field separator used for aggregated tag lists.
const String kTagSeparator = '\u001f';

/// How a note is rendered and edited.
enum NoteType {
  text('text'),
  rich('rich'),
  checklist('checklist'),
  drawing('drawing');

  const NoteType(this.storage);

  final String storage;

  static NoteType fromStorage(String? value) {
    return switch (value) {
      'rich' => NoteType.rich,
      'checklist' => NoteType.checklist,
      'drawing' => NoteType.drawing,
      _ => NoteType.text,
    };
  }

  bool get isChecklist => this == NoteType.checklist;
}

/// Result ordering used by list and search surfaces (F-040).
enum NoteSort {
  updated('updated', 'Last modified'),
  created('created', 'Date created'),
  titleAsc('title_asc', 'Title A–Z'),
  titleDesc('title_desc', 'Title Z–A'),
  custom('custom', 'Custom order');

  const NoteSort(this.storage, this.label);

  final String storage;
  final String label;

  static NoteSort fromStorage(String? value) {
    for (final NoteSort sort in NoteSort.values) {
      if (sort.storage == value) {
        return sort;
      }
    }
    return NoteSort.updated;
  }
}

/// Grid or list composition for the note home (F-030).
enum NoteViewMode {
  grid('grid'),
  list('list');

  const NoteViewMode(this.storage);

  final String storage;

  static NoteViewMode fromStorage(String? value) {
    return value == 'grid' ? NoteViewMode.grid : NoteViewMode.list;
  }
}

/// Search scope lets users find archived or trashed notes without leaving
/// search (F-044).
enum SearchScope {
  active('active', 'Notes'),
  archived('archived', 'Archive'),
  trash('trash', 'Trash'),
  all('all', 'Everything');

  const SearchScope(this.storage, this.label);

  final String storage;
  final String label;

  static SearchScope fromStorage(String? value) {
    for (final SearchScope scope in SearchScope.values) {
      if (scope.storage == value) {
        return scope;
      }
    }
    return SearchScope.active;
  }
}

/// A user-defined category. Counts are derived at query time.
@immutable
class Category {
  const Category({
    required this.id,
    required this.uuid,
    required this.name,
    required this.colorHex,
    required this.sortOrder,
    this.icon,
    this.description,
    this.noteCount = 0,
    this.lockId,
    this.createdAt,
    this.updatedAt,
  });

  factory Category.fromRow(Map<String, Object?> row) {
    return Category(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      name: row['name'] as String? ?? '',
      description: row['description'] as String?,
      colorHex: row['color'] as String? ?? '#149EFE',
      icon: row['icon'] as String?,
      sortOrder: (row['sort_order'] as num?)?.toDouble() ?? 0,
      noteCount: (row['note_count'] as num?)?.toInt() ?? 0,
      lockId: (row['lock_id'] as num?)?.toInt(),
      createdAt: _date(row['created_at']),
      updatedAt: _date(row['updated_at']),
    );
  }

  final int id;
  final String uuid;
  final String name;
  final String? description;
  final String colorHex;
  final String? icon;
  final double sortOrder;
  final int noteCount;
  final int? lockId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isLocked => lockId != null;

  Color get color => colorFromHex(colorHex);

  Category copyWith({
    String? name,
    String? description,
    String? colorHex,
    String? icon,
    double? sortOrder,
    int? noteCount,
    int? lockId,
    bool clearLock = false,
  }) {
    return Category(
      id: id,
      uuid: uuid,
      name: name ?? this.name,
      description: description ?? this.description,
      colorHex: colorHex ?? this.colorHex,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
      noteCount: noteCount ?? this.noteCount,
      lockId: clearLock ? null : (lockId ?? this.lockId),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// A many-to-many label attached to notes.
@immutable
class Tag {
  const Tag({
    required this.id,
    required this.uuid,
    required this.name,
    required this.colorHex,
    this.noteCount = 0,
    this.sortOrder = 0,
    this.createdAt,
  });

  factory Tag.fromRow(Map<String, Object?> row) {
    return Tag(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      name: row['name'] as String? ?? '',
      colorHex: row['color'] as String? ?? '#8998A7',
      noteCount: (row['note_count'] as num?)?.toInt() ?? 0,
      sortOrder: (row['sort_order'] as num?)?.toDouble() ?? 0,
      createdAt: _date(row['created_at']),
    );
  }

  final int id;
  final String uuid;
  final String name;
  final String colorHex;
  final int noteCount;
  final double sortOrder;
  final DateTime? createdAt;

  Color get color => colorFromHex(colorHex, fallback: const Color(0xFF8998A7));

  Tag copyWith({
    String? name,
    String? colorHex,
    int? noteCount,
    double? sortOrder,
  }) {
    return Tag(
      id: id,
      uuid: uuid,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      noteCount: noteCount ?? this.noteCount,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
    );
  }
}

/// Lightweight list projection used by the home and search surfaces.
@immutable
class NoteSummary {
  const NoteSummary({
    required this.id,
    required this.uuid,
    required this.title,
    required this.plainText,
    required this.noteType,
    required this.pinned,
    required this.favorite,
    required this.archived,
    required this.locked,
    required this.hasChecklist,
    required this.wordCount,
    required this.updatedAt,
    this.categoryId,
    this.categoryName,
    this.categoryColorHex,
    this.deletedAt,
    this.createdAt,
    this.hasAttachments = false,
    this.backgroundId,
    this.stickyColor,
    this.sortOrder = 0,
    this.tags = const <String>[],
  });

  factory NoteSummary.fromRow(Map<String, Object?> row) {
    final int updated = (row['updated_at'] as num?)?.toInt() ?? 0;
    final DateTime? deleted = _date(row['deleted_at']);
    return NoteSummary(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      title: row['title'] as String? ?? '',
      plainText: row['plain_text'] as String? ?? '',
      noteType: row['note_type'] as String? ?? 'text',
      categoryId: (row['category_id'] as num?)?.toInt(),
      categoryName: row['category_name'] as String?,
      categoryColorHex: row['category_color'] as String?,
      pinned: (row['pinned'] as num?)?.toInt() == 1,
      favorite: (row['favorite'] as num?)?.toInt() == 1,
      archived: (row['archived'] as num?)?.toInt() == 1,
      deletedAt: deleted,
      locked: (row['locked'] as num?)?.toInt() == 1,
      hasChecklist:
          (row['has_checklist'] as num?)?.toInt() == 1 ||
          (row['note_type'] as String?) == 'checklist',
      hasAttachments: (row['has_attachments'] as num?)?.toInt() == 1,
      wordCount: (row['word_count'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated, isUtc: true),
      createdAt: _date(row['created_at']),
      backgroundId: (row['background_id'] as num?)?.toInt(),
      stickyColor: row['sticky_color'] as String?,
      sortOrder: (row['sort_order'] as num?)?.toDouble() ?? 0,
      tags: _splitTags(row['tag_names']),
    );
  }

  final int id;
  final String uuid;
  final String title;
  final String plainText;
  final String noteType;
  final int? categoryId;
  final String? categoryName;
  final String? categoryColorHex;
  final bool pinned;
  final bool favorite;
  final bool archived;
  final bool locked;
  final bool hasChecklist;
  final bool hasAttachments;
  final int wordCount;
  final DateTime updatedAt;
  final DateTime? createdAt;
  final DateTime? deletedAt;
  final int? backgroundId;
  final String? stickyColor;
  final double sortOrder;
  final List<String> tags;

  Color? get categoryColor =>
      categoryColorHex == null ? null : colorFromHex(categoryColorHex!);

  NoteType get type => NoteType.fromStorage(noteType);

  String get displayTitle => title.trim().isEmpty ? 'Untitled note' : title;
}

/// Full note row, loaded for the reader and editor.
@immutable
class Note {
  const Note({
    required this.id,
    required this.uuid,
    required this.title,
    required this.contentDelta,
    required this.plainText,
    required this.noteType,
    required this.pinned,
    required this.favorite,
    required this.archived,
    required this.locked,
    required this.wordCount,
    required this.hasChecklist,
    required this.hasAttachments,
    required this.fontSize,
    required this.lineHeight,
    required this.textAlign,
    required this.createdAt,
    required this.updatedAt,
    this.titleDelta,
    this.contentHtml,
    this.contentVersion = 1,
    this.categoryId,
    this.categoryName,
    this.categoryColorHex,
    this.notebookId,
    this.pinTime,
    this.archivedAt,
    this.deletedAt,
    this.lockId,
    this.backgroundId,
    this.customBackgroundId,
    this.stickyColor,
    this.stickyType = 0,
    this.fontKey,
    this.imageSize = 0,
    this.createdFrom,
    this.platformSource,
    this.appVersion,
    this.locationName,
    this.sortOrder = 0,
    this.sourceMeta,
    this.tags = const <Tag>[],
  });

  factory Note.fromRow(
    Map<String, Object?> row, {
    List<Tag> tags = const <Tag>[],
  }) {
    return Note(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      title: row['title'] as String? ?? '',
      titleDelta: row['title_delta'] as String?,
      contentDelta: row['content_delta'] as String? ?? '[]',
      contentHtml: row['content_html'] as String?,
      contentVersion: (row['content_version'] as num?)?.toInt() ?? 1,
      plainText: row['plain_text'] as String? ?? '',
      noteType: row['note_type'] as String? ?? 'text',
      categoryId: (row['category_id'] as num?)?.toInt(),
      categoryName: row['category_name'] as String?,
      categoryColorHex: row['category_color'] as String?,
      notebookId: (row['notebook_id'] as num?)?.toInt(),
      pinned: (row['pinned'] as num?)?.toInt() == 1,
      pinTime: (row['pin_time'] as num?)?.toInt(),
      favorite: (row['favorite'] as num?)?.toInt() == 1,
      archived: (row['archived'] as num?)?.toInt() == 1,
      archivedAt: _date(row['archived_at']),
      deletedAt: _date(row['deleted_at']),
      locked: (row['locked'] as num?)?.toInt() == 1,
      lockId: (row['lock_id'] as num?)?.toInt(),
      backgroundId: (row['background_id'] as num?)?.toInt(),
      customBackgroundId: (row['custom_background_id'] as num?)?.toInt(),
      stickyColor: row['sticky_color'] as String?,
      stickyType: (row['sticky_type'] as num?)?.toInt() ?? 0,
      fontKey: row['font_key'] as String?,
      fontSize: (row['font_size'] as num?)?.toDouble() ?? 16,
      lineHeight: (row['line_height'] as num?)?.toDouble() ?? 1.4,
      textAlign: (row['text_align'] as num?)?.toInt() ?? 0,
      imageSize: (row['image_size'] as num?)?.toInt() ?? 0,
      wordCount: (row['word_count'] as num?)?.toInt() ?? 0,
      hasChecklist: (row['has_checklist'] as num?)?.toInt() == 1,
      hasAttachments: (row['has_attachments'] as num?)?.toInt() == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (row['updated_at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
      createdFrom: row['created_from'] as String?,
      platformSource: row['platform_source'] as String?,
      appVersion: row['app_version'] as String?,
      locationName: row['location_name'] as String?,
      sortOrder: (row['sort_order'] as num?)?.toDouble() ?? 0,
      sourceMeta: row['source_meta'] as String?,
      tags: tags,
    );
  }

  final int id;
  final String uuid;
  final String title;
  final String? titleDelta;
  final String contentDelta;
  final String? contentHtml;
  final int contentVersion;
  final String plainText;
  final String noteType;
  final int? categoryId;
  final String? categoryName;
  final String? categoryColorHex;
  final int? notebookId;
  final bool pinned;
  final int? pinTime;
  final bool favorite;
  final bool archived;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final bool locked;
  final int? lockId;
  final int? backgroundId;
  final int? customBackgroundId;
  final String? stickyColor;
  final int stickyType;
  final String? fontKey;
  final double fontSize;
  final double lineHeight;
  final int textAlign;
  final int imageSize;
  final int wordCount;
  final bool hasChecklist;
  final bool hasAttachments;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdFrom;
  final String? platformSource;
  final String? appVersion;
  final String? locationName;
  final double sortOrder;
  final String? sourceMeta;
  final List<Tag> tags;

  NoteType get type => NoteType.fromStorage(noteType);

  bool get isTrashed => deletedAt != null;

  Color? get categoryColor =>
      categoryColorHex == null ? null : colorFromHex(categoryColorHex!);

  String get displayTitle => title.trim().isEmpty ? 'Untitled note' : title;

  /// Tag names are used by the reader and to build FTS rows.
  String get tagNames => tags.map((Tag tag) => tag.name).join(' ');

  Note copyWith({
    String? title,
    String? contentDelta,
    String? plainText,
    String? noteType,
    int? categoryId,
    bool? pinned,
    bool? favorite,
    bool? archived,
    bool? locked,
    int? wordCount,
    bool? hasChecklist,
    DateTime? updatedAt,
    List<Tag>? tags,
  }) {
    return Note(
      id: id,
      uuid: uuid,
      title: title ?? this.title,
      titleDelta: titleDelta,
      contentDelta: contentDelta ?? this.contentDelta,
      contentHtml: contentHtml,
      contentVersion: contentVersion,
      plainText: plainText ?? this.plainText,
      noteType: noteType ?? this.noteType,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName,
      categoryColorHex: categoryColorHex,
      notebookId: notebookId,
      pinned: pinned ?? this.pinned,
      pinTime: pinTime,
      favorite: favorite ?? this.favorite,
      archived: archived ?? this.archived,
      archivedAt: archivedAt,
      deletedAt: deletedAt,
      locked: locked ?? this.locked,
      lockId: lockId,
      backgroundId: backgroundId,
      customBackgroundId: customBackgroundId,
      stickyColor: stickyColor,
      stickyType: stickyType,
      fontKey: fontKey,
      fontSize: fontSize,
      lineHeight: lineHeight,
      textAlign: textAlign,
      imageSize: imageSize,
      wordCount: wordCount ?? this.wordCount,
      hasChecklist: hasChecklist ?? this.hasChecklist,
      hasAttachments: hasAttachments,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdFrom: createdFrom,
      platformSource: platformSource,
      appVersion: appVersion,
      locationName: locationName,
      sortOrder: sortOrder,
      sourceMeta: sourceMeta,
      tags: tags ?? this.tags,
    );
  }
}

/// An image, file, audio clip, drawing, or PDF attached to a note.
@immutable
class Attachment {
  const Attachment({
    required this.id,
    required this.noteId,
    required this.kind,
    required this.createdAt,
    this.name,
    this.localPath,
    this.mimeType,
    this.byteSize,
    this.width,
    this.height,
    this.durationMs,
  });

  factory Attachment.fromRow(Map<String, Object?> row) {
    return Attachment(
      id: row['id'] as int,
      noteId: (row['note_id'] as num?)?.toInt() ?? 0,
      kind: row['kind'] as String? ?? 'file',
      name: row['name'] as String?,
      localPath: row['local_path'] as String?,
      mimeType: row['mime_type'] as String?,
      byteSize: (row['byte_size'] as num?)?.toInt(),
      width: (row['width'] as num?)?.toInt(),
      height: (row['height'] as num?)?.toInt(),
      durationMs: (row['duration_ms'] as num?)?.toInt(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
    );
  }

  final int id;
  final int noteId;
  final String kind;
  final String? name;
  final String? localPath;
  final String? mimeType;
  final int? byteSize;
  final int? width;
  final int? height;
  final int? durationMs;
  final DateTime createdAt;

  bool get isImage => kind == 'image';
}

/// One checklist line, mirrored from the canonical Delta on save.
@immutable
class ChecklistItem {
  const ChecklistItem({
    this.id,
    required this.index,
    required this.text,
    required this.checked,
    this.indent = 0,
  });

  factory ChecklistItem.fromRow(Map<String, Object?> row) {
    return ChecklistItem(
      id: (row['id'] as num?)?.toInt(),
      index: (row['item_index'] as num?)?.toInt() ?? 0,
      text: row['text'] as String? ?? '',
      checked: (row['checked'] as num?)?.toInt() == 1,
    );
  }

  final int? id;
  final int index;
  final String text;
  final bool checked;
  final int indent;

  ChecklistItem copyWith({
    int? index,
    String? text,
    bool? checked,
    int? indent,
  }) {
    return ChecklistItem(
      id: id,
      index: index ?? this.index,
      text: text ?? this.text,
      checked: checked ?? this.checked,
      indent: indent ?? this.indent,
    );
  }
}

/// A saved snapshot of a note (F-010).
@immutable
class NoteVersion {
  const NoteVersion({
    required this.id,
    required this.noteId,
    required this.title,
    required this.contentDelta,
    required this.plainText,
    required this.createdAt,
    this.reason,
  });

  factory NoteVersion.fromRow(Map<String, Object?> row) {
    return NoteVersion(
      id: row['id'] as int,
      noteId: (row['note_id'] as num?)?.toInt() ?? 0,
      title: row['title'] as String? ?? '',
      contentDelta: row['content_delta'] as String? ?? '[]',
      plainText: row['plain_text'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
      reason: row['reason'] as String?,
    );
  }

  final int id;
  final int noteId;
  final String title;
  final String contentDelta;
  final String plainText;
  final DateTime createdAt;
  final String? reason;
}

/// Repeat cadence for a note reminder (F-055/F-056).
enum ReminderRepeat {
  none('none', 'Does not repeat'),
  daily('daily', 'Every day'),
  weekly('weekly', 'Every week');

  const ReminderRepeat(this.storage, this.label);

  final String storage;
  final String label;

  static ReminderRepeat fromStorage(String? value) {
    for (final ReminderRepeat repeat in ReminderRepeat.values) {
      if (repeat.storage == value) {
        return repeat;
      }
    }
    return ReminderRepeat.none;
  }

  bool get isRepeating => this != ReminderRepeat.none;
}

/// A scheduled note reminder (S-36, F-055..F-061).
///
/// [triggerAt] is stored in UTC. For repeating reminders it is the next
/// occurrence; the reminder repository advances it whenever the app opens.
@immutable
class Reminder {
  const Reminder({
    required this.id,
    required this.uuid,
    required this.noteId,
    required this.triggerAt,
    required this.repeat,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
    this.noteTitle,
    this.noteUuid,
    this.timezoneName,
    this.ringtoneUri,
    this.snoozeMinutes = 10,
    this.lastFiredAt,
  });

  factory Reminder.fromRow(Map<String, Object?> row) {
    final int trigger = (row['trigger_at'] as num?)?.toInt() ?? 0;
    final int created = (row['created_at'] as num?)?.toInt() ?? 0;
    final int updated = (row['updated_at'] as num?)?.toInt() ?? created;
    final int? fired = (row['last_fired_at'] as num?)?.toInt();
    return Reminder(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      noteId: (row['note_id'] as num?)?.toInt() ?? 0,
      noteTitle: row['note_title'] as String?,
      noteUuid: row['note_uuid'] as String?,
      triggerAt: DateTime.fromMillisecondsSinceEpoch(trigger, isUtc: true),
      timezoneName: row['timezone'] as String?,
      repeat: ReminderRepeat.fromStorage(row['repeat_rule'] as String?),
      ringtoneUri: row['ringtone_uri'] as String?,
      snoozeMinutes: (row['snooze_minutes'] as num?)?.toInt() ?? 10,
      lastFiredAt: fired == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(fired, isUtc: true),
      enabled: (row['enabled'] as num?)?.toInt() == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(created, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated, isUtc: true),
    );
  }

  final int id;
  final String uuid;
  final int noteId;
  final String? noteTitle;
  final String? noteUuid;
  final DateTime triggerAt;
  final String? timezoneName;
  final ReminderRepeat repeat;
  final String? ringtoneUri;
  final int snoozeMinutes;
  final DateTime? lastFiredAt;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Stable notification id. Snoozes use a separate range so cancelling a
  /// reminder never removes a pending snooze from another note.
  int get notificationId => 10000 + id;
  int get snoozeNotificationId => 20000 + id;

  DateTime get localTriggerAt => triggerAt.toLocal();

  String get displayNoteTitle {
    final String value = noteTitle?.trim() ?? '';
    return value.isEmpty ? 'Untitled note' : value;
  }

  bool get isPast => !triggerAt.isAfter(DateTime.now());

  Reminder copyWith({
    DateTime? triggerAt,
    ReminderRepeat? repeat,
    String? ringtoneUri,
    int? snoozeMinutes,
    DateTime? lastFiredAt,
    bool? enabled,
    DateTime? updatedAt,
    bool clearRingtone = false,
  }) {
    return Reminder(
      id: id,
      uuid: uuid,
      noteId: noteId,
      noteTitle: noteTitle,
      noteUuid: noteUuid,
      triggerAt: triggerAt ?? this.triggerAt,
      timezoneName: timezoneName,
      repeat: repeat ?? this.repeat,
      ringtoneUri: clearRingtone ? null : (ringtoneUri ?? this.ringtoneUri),
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      lastFiredAt: lastFiredAt ?? this.lastFiredAt,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Payload for creating a new note.
@immutable
class NewNote {
  const NewNote({
    required this.title,
    required this.contentDelta,
    required this.plainText,
    required this.noteType,
    this.categoryId,
    this.createdFrom = 'app',
    this.platformSource = 'app',
    this.pinned = false,
    this.favorite = false,
    this.sortOrder,
    this.fontKey,
    this.fontSize = 16,
    this.lineHeight = 1.4,
    this.textAlign = 0,
    this.backgroundId,
    this.customBackgroundId,
    this.stickyColor,
    this.createdAt,
  });

  final String title;
  final String contentDelta;
  final String plainText;
  final NoteType noteType;
  final int? categoryId;
  final String createdFrom;
  final String platformSource;
  final bool pinned;
  final bool favorite;
  final DateTime? createdAt;
  final double? sortOrder;
  final String? fontKey;
  final double fontSize;
  final double lineHeight;
  final int textAlign;
  final int? backgroundId;
  final int? customBackgroundId;
  final String? stickyColor;
}

/// Filters accepted by [NotesDao.search] (F-042, F-044).
@immutable
class SearchRequest {
  const SearchRequest({
    this.text = '',
    this.scope = SearchScope.active,
    this.noteType,
    this.categoryId,
    this.tagId,
    this.hasAttachments,
    this.locked,
    this.hasColor,
    this.backgroundId,
    this.stickyColor,
    this.limit = 100,
  });

  final String text;
  final SearchScope scope;
  final NoteType? noteType;
  final int? categoryId;
  final int? tagId;
  final bool? hasAttachments;
  final bool? locked;
  final bool? hasColor;
  final int? backgroundId;
  final String? stickyColor;
  final int limit;

  bool get hasFilters =>
      noteType != null ||
      categoryId != null ||
      tagId != null ||
      hasAttachments != null ||
      locked != null ||
      hasColor != null ||
      backgroundId != null ||
      stickyColor != null ||
      scope != SearchScope.active;

  SearchRequest copyWith({
    String? text,
    SearchScope? scope,
    NoteType? noteType,
    int? categoryId,
    int? tagId,
    bool? hasAttachments,
    bool? locked,
    bool? hasColor,
    int? backgroundId,
    String? stickyColor,
    bool clearNoteType = false,
    bool clearCategory = false,
    bool clearTag = false,
    bool clearAttachments = false,
    bool clearLocked = false,
    bool clearColor = false,
    bool clearBackground = false,
    bool clearStickyColor = false,
  }) {
    return SearchRequest(
      text: text ?? this.text,
      scope: scope ?? this.scope,
      noteType: clearNoteType ? null : (noteType ?? this.noteType),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      tagId: clearTag ? null : (tagId ?? this.tagId),
      hasAttachments: clearAttachments
          ? null
          : (hasAttachments ?? this.hasAttachments),
      locked: clearLocked ? null : (locked ?? this.locked),
      hasColor: clearColor ? null : (hasColor ?? this.hasColor),
      backgroundId: clearBackground
          ? null
          : (backgroundId ?? this.backgroundId),
      stickyColor: clearStickyColor ? null : (stickyColor ?? this.stickyColor),
      limit: limit,
    );
  }
}

DateTime? _date(Object? value) {
  final int? millis = (value as num?)?.toInt();
  if (millis == null || millis == 0) {
    return null;
  }
  return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}

List<String> _splitTags(Object? value) {
  final String raw = value as String? ?? '';
  if (raw.isEmpty) {
    return const <String>[];
  }
  return raw
      .split(kTagSeparator)
      .where((String tag) => tag.isNotEmpty)
      .toList(growable: false);
}
