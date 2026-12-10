import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/database/daos/categories_dao.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/daos/widgets_dao.dart';
import '../../core/database/models.dart';
import '../../core/storage/app_paths.dart';
import 'widget_models.dart';
import 'widget_style_catalog.dart';

/// Coordinates widget configuration, preview data, and the payload sent to the
/// native home-screen providers.
class WidgetRepository {
  WidgetRepository(this._dao, this._notes, this._categories, this._paths);

  final WidgetsDao _dao;
  final NotesDao _notes;
  final CategoriesDao _categories;
  final AppPaths _paths;

  Future<List<AppWidget>> list() async {
    final List<Map<String, Object?>> rows = await _dao.listRows();
    return rows.map(AppWidget.fromRow).toList(growable: false);
  }

  Future<AppWidget?> byId(int id) async {
    final Map<String, Object?>? row = await _dao.rowById(id);
    return row == null ? null : AppWidget.fromRow(row);
  }

  Future<int> create(WidgetDraft draft) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final String platformId = 'local_${const Uuid().v4()}';
    return _dao.insert(
      platformWidgetId: platformId,
      family: draft.family.storage,
      styleId: draft.config.styleId,
      noteId: draft.noteId,
      categoryId: draft.categoryId,
      configJson: jsonEncode(draft.config.toJson()),
      createdAt: now,
    );
  }

  Future<void> update(int id, WidgetDraft draft) {
    return _dao.update(
      id,
      styleId: draft.config.styleId,
      noteId: draft.noteId,
      categoryId: draft.categoryId,
      configJson: jsonEncode(draft.config.toJson()),
      updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
  }

  Future<void> delete(int id) => _dao.delete(id);

  /// Mirrors the Dart catalog into `widget_styles`. Runs after the database
  /// opens, so the table is complete even if the app updates its presets.
  Future<void> seedStyles() {
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      for (final (int index, WidgetStyle style)
          in WidgetStyleCatalog.all.indexed)
        <String, Object?>{
          'id': style.id,
          'family': style.family.storage,
          'name': style.name,
          'config_json': jsonEncode(style.toJson()),
          'is_custom': 0,
          'sort_order': index,
        },
    ];
    return _dao.syncStyles(rows);
  }

  /// Resolves the selected note, category, or calendar into preview content.
  Future<WidgetPreviewData> preview(WidgetDraft draft) async {
    switch (draft.family) {
      case WidgetFamily.note:
        return _notePreview(draft);
      case WidgetFamily.category:
        return _categoryPreview(draft);
      case WidgetFamily.calendarMonth:
      case WidgetFamily.calendarWeek:
        return _calendarPreview(draft.family);
      case WidgetFamily.shortcut:
        return WidgetPreviewData(
          title: 'Quick capture',
          subtitle: 'One tap to begin',
          shortcutAction: draft.config.shortcutAction,
        );
    }
  }

  /// One payload per family, used by the native providers. If the user has not
  /// configured a family yet, the latest note/category is used so the system
  /// gallery still shows something useful.
  Future<Map<WidgetFamily, Map<String, dynamic>>>
  buildPlatformPayloads() async {
    final List<AppWidget> widgets = await list();
    final Map<WidgetFamily, AppWidget> chosen = <WidgetFamily, AppWidget>{};
    for (final AppWidget widget in widgets) {
      chosen.putIfAbsent(widget.family, () => widget);
    }

    final Map<WidgetFamily, Map<String, dynamic>> payloads =
        <WidgetFamily, Map<String, dynamic>>{};
    for (final WidgetFamily family in WidgetFamily.values) {
      final AppWidget? widget = chosen[family];
      final WidgetDraft draft = widget == null
          ? await _defaultDraft(family)
          : WidgetDraft.fromWidget(widget);
      final WidgetPreviewData data = await preview(draft);
      payloads[family] = data.toJson(family, draft.config);
    }
    return payloads;
  }

  Future<WidgetDraft> _defaultDraft(WidgetFamily family) async {
    final WidgetConfig config = WidgetConfig(styleId: family.defaultStyleId);
    switch (family) {
      case WidgetFamily.note:
        final List<NoteSummary> notes = await _notes.list(
          const NoteQuery(),
          limit: 1,
        );
        return WidgetDraft(
          family: family,
          config: config,
          noteId: notes.isEmpty ? null : notes.first.id,
        );
      case WidgetFamily.category:
        final List<Category> categories = await _categories.list();
        return WidgetDraft(
          family: family,
          config: config,
          categoryId: categories.isEmpty ? null : categories.first.id,
        );
      case WidgetFamily.calendarMonth:
      case WidgetFamily.calendarWeek:
      case WidgetFamily.shortcut:
        return WidgetDraft(family: family, config: config);
    }
  }

  Future<WidgetPreviewData> _notePreview(WidgetDraft draft) async {
    final int? noteId = draft.noteId;
    if (noteId == null) {
      return WidgetPreviewData.sample(WidgetFamily.note).copyWith(
        title: 'Choose a note',
        subtitle: 'Tap to pick one',
        body: 'Your note will appear here after you choose it.',
        checklist: const <WidgetChecklistLine>[],
        noteContent: draft.config.noteContent,
      );
    }
    final Note? note = await _notes.byId(noteId);
    if (note == null) {
      return WidgetPreviewData.sample(WidgetFamily.note).copyWith(
        title: 'Note unavailable',
        subtitle: 'It may have been deleted',
        body: 'Edit this widget to choose another note.',
        checklist: const <WidgetChecklistLine>[],
        noteContent: draft.config.noteContent,
      );
    }
    if (note.locked) {
      // Locked note bodies never leave the app through a widget preview.
      return WidgetPreviewData(
        title: 'Locked note',
        subtitle: 'Private',
        body: 'Open MyNotes to unlock this note.',
        noteId: note.id,
        noteUuid: note.uuid,
        noteContent: draft.config.noteContent,
      );
    }

    final List<ChecklistItem> checklist = await _notes.checklistItems(noteId);
    final List<Attachment> attachments = await _notes.attachmentsForNote(
      noteId,
    );
    String? imagePath;
    for (final Attachment attachment in attachments) {
      if (attachment.kind == 'image' && attachment.localPath != null) {
        imagePath = _paths.resolve(attachment.localPath!);
        break;
      }
    }

    final String body = _trim(note.plainText, 240);
    return WidgetPreviewData(
      title: note.displayTitle,
      subtitle: note.categoryName?.trim().isNotEmpty == true
          ? note.categoryName!
          : 'Note',
      body: body,
      checklist: checklist
          .take(8)
          .map(
            (ChecklistItem item) =>
                WidgetChecklistLine(text: item.text, checked: item.checked),
          )
          .toList(growable: false),
      noteId: note.id,
      noteUuid: note.uuid,
      categoryName: note.categoryName,
      categoryColorHex: note.categoryColorHex,
      imagePath: imagePath,
      noteContent: draft.config.noteContent,
    );
  }

  Future<WidgetPreviewData> _categoryPreview(WidgetDraft draft) async {
    final int? categoryId = draft.categoryId;
    if (categoryId == null) {
      return WidgetPreviewData.sample(WidgetFamily.category).copyWith(
        title: 'Choose a category',
        subtitle: 'Tap to pick one',
        notes: const <WidgetNoteLine>[],
      );
    }
    final Category? category = await _categories.byId(categoryId);
    if (category == null) {
      return WidgetPreviewData.sample(WidgetFamily.category).copyWith(
        title: 'Category unavailable',
        subtitle: 'It may have been deleted',
        notes: const <WidgetNoteLine>[],
      );
    }
    final List<NoteSummary> notes = await _notes.list(
      NoteQuery(collection: NoteCollection.category, categoryId: category.id),
      limit: 5,
    );
    return WidgetPreviewData(
      title: category.name,
      subtitle: notes.isEmpty
          ? 'No notes yet'
          : '${category.noteCount} ${category.noteCount == 1 ? 'note' : 'notes'}',
      categoryName: category.name,
      categoryColorHex: category.colorHex,
      notes: notes
          .map(
            (NoteSummary note) => WidgetNoteLine(
              title: note.locked ? 'Locked note' : note.displayTitle,
              subtitle: note.locked
                  ? 'Unlock in MyNotes'
                  : _trim(note.plainText, 70),
              noteId: note.id,
              noteUuid: note.uuid,
            ),
          )
          .toList(growable: false),
    );
  }

  Future<WidgetPreviewData> _calendarPreview(WidgetFamily family) async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime start;
    final DateTime end;
    final DateTime month;
    if (family == WidgetFamily.calendarMonth) {
      month = DateTime(now.year, now.month);
      start = month;
      end = DateTime(now.year, now.month + 1);
    } else {
      month = DateTime(now.year, now.month);
      start = today.subtract(Duration(days: today.weekday - 1));
      end = start.add(const Duration(days: 7));
    }
    final Map<DateTime, int> counts = await _notes.calendarCounts(start, end);
    final int todayCount = counts[today] ?? 0;
    return WidgetPreviewData(
      title: family == WidgetFamily.calendarMonth ? 'This month' : 'This week',
      subtitle: todayCount == 1 ? '1 note today' : '$todayCount notes today',
      calendarCounts: counts,
      month: month,
      today: today,
    );
  }

  static String _trim(String value, int max) {
    final String collapsed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.length <= max) {
      return collapsed;
    }
    return '${collapsed.substring(0, max).trimRight()}…';
  }
}
