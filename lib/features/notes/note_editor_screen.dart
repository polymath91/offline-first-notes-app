import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/security/lock_controller.dart';
import '../../core/settings/editor_draft_repository.dart';
import '../../core/settings/editing_defaults.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/color_hex.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../capture/catalog/catalog_models.dart';
import '../capture/catalog/font_catalog.dart';
import '../capture/catalog/note_background_catalog.dart';
import '../capture/catalog/template_catalog.dart';
import '../capture/data/attachment_repository.dart';
import '../capture/data/capture_providers.dart';
import '../capture/data/drawing_repository.dart';
import '../capture/screens/background_screens.dart';
import '../capture/screens/drawing_studio_screen.dart';
import '../capture/screens/image_editor_screen.dart';
import '../capture/widgets/attachment_widgets.dart';
import '../capture/widgets/audio_player_sheet.dart';
import '../capture/widgets/audio_recorder_sheet.dart';
import '../capture/widgets/background_widgets.dart';
import '../capture/widgets/color_picker_sheet.dart';
import '../capture/widgets/emoji_picker_sheet.dart';
import '../capture/widgets/local_image_embed.dart';
import '../capture/widgets/speech_sheet.dart';
import '../capture/widgets/typography_sheet.dart';
import '../categories/category_dialogs.dart';
import '../locks/lock_flows.dart';
import '../tags/tag_dialogs.dart';
import 'note_refresh.dart';
import 'note_options_sheet.dart';

enum _SaveState { saved, dirty, saving, error }

/// S-12/S-13 — a single editor that switches between Quill rich text and a
/// structured checklist while always storing canonical Delta JSON.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.noteId,
    this.initialType = NoteType.text,
    this.useDraft = false,
    this.initialCreatedAt,
  });

  final int? noteId;
  final NoteType initialType;
  final bool useDraft;

  /// Used by the calendar's "new note for this day" action.
  final DateTime? initialCreatedAt;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen>
    with WidgetsBindingObserver {
  final TextEditingController _title = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final List<_ChecklistEntry> _checklist = <_ChecklistEntry>[];

  QuillController? _quill;
  StreamSubscription<DocChange>? _quillChanges;
  Timer? _debounce;

  int? _noteId;
  NoteType _type = NoteType.text;
  int? _categoryId;
  String? _categoryName;
  Color? _categoryColor;
  Set<int> _tagIds = <int>{};
  List<Tag> _tags = <Tag>[];
  List<Attachment> _attachments = const <Attachment>[];
  String _fontKey = 'manrope';
  double _fontSize = 16;
  double _lineHeight = 1.4;
  int _textAlign = 0;
  int? _backgroundId;
  int? _customBackgroundId;
  String? _customBackgroundPath;
  Color? _customBackgroundTint;
  bool _customBackgroundDark = false;
  String? _stickyColor;
  List<String> _toolbarOrder = const <String>[
    'image',
    'drawing',
    'audio',
    'file',
    'speech',
    'emoji',
    'color',
    'highlight',
    'typography',
    'background',
    'template',
  ];
  String? _loadError;
  bool _lockedBlocked = false;
  int? _blockedCategoryId;
  bool _loading = true;
  bool _initializing = true;
  bool _dirty = false;
  bool _saving = false;
  bool _saveQueued = false;
  bool _closing = false;
  _SaveState _saveState = _SaveState.saved;

  final List<_ChecklistSnapshot> _checklistUndo = <_ChecklistSnapshot>[];
  final List<_ChecklistSnapshot> _checklistRedo = <_ChecklistSnapshot>[];
  int _nextChecklistKey = 1;

  bool get _isChecklist => _type == NoteType.checklist;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _type = widget.initialType;
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _quillChanges?.cancel();
    _quill?.dispose();
    _title.dispose();
    _titleFocus.dispose();
    for (final _ChecklistEntry entry in _checklist) {
      entry.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_save(force: true));
    }
  }

  Future<void> _load() async {
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final EditingDefaults defaults = await ref.read(
        editingDefaultsProvider.future,
      );
      _toolbarOrder = defaults.toolbarOrder;
      Note? note;
      if (widget.noteId != null) {
        note = await bootstrap.notes.byId(widget.noteId!);
      } else if (widget.useDraft) {
        final EditorDraft? draft = await bootstrap.drafts.load();
        if (draft != null) {
          await _applyDraft(draft);
        }
      }

      if (note != null) {
        final Set<int> unlocked = ref.read(unlockedNoteIdsProvider);
        if (note.locked && !unlocked.contains(note.id)) {
          _noteId = note.id;
          _blockedCategoryId = null;
          _lockedBlocked = true;
          return;
        }
        final int? categoryId = note.categoryId;
        if (categoryId != null) {
          final Set<int> lockedCategories =
              ref.read(lockedCategoryIdsProvider).valueOrNull ?? const <int>{};
          final Set<int> unlockedCategories = ref.read(
            unlockedCategoryIdsProvider,
          );
          if (lockedCategories.contains(categoryId) &&
              !unlockedCategories.contains(categoryId)) {
            _noteId = note.id;
            _blockedCategoryId = categoryId;
            _lockedBlocked = true;
            return;
          }
        }
        _lockedBlocked = false;
        _blockedCategoryId = null;
        _noteId = note.id;
        _type = note.type;
        _categoryId = note.categoryId;
        _categoryName = note.categoryName;
        _categoryColor = note.categoryColor;
        _tags = note.tags;
        _tagIds = note.tags.map((Tag tag) => tag.id).toSet();
        _fontKey = note.fontKey ?? defaults.fontKey;
        _fontSize = note.fontSize;
        _lineHeight = note.lineHeight;
        _textAlign = note.textAlign;
        _backgroundId = note.backgroundId;
        _customBackgroundId = note.customBackgroundId;
        _stickyColor = note.stickyColor;
        _title.text = note.title;
        if (note.type == NoteType.checklist) {
          _loadChecklistFromDelta(note.contentDelta);
        } else {
          _quill = _createQuillController(note.contentDelta);
        }
        _saveState = _SaveState.saved;
        _dirty = false;
        await _loadAttachments();
        await _resolveCustomBackground();
      } else {
        _type = widget.initialType;
        _fontKey = defaults.fontKey;
        _fontSize = defaults.fontSize;
        _lineHeight = defaults.lineHeight;
        _textAlign = defaults.textAlign;
        _backgroundId = defaults.backgroundId;
        _stickyColor = defaults.stickyColor;
        if (_type == NoteType.checklist && _checklist.isEmpty) {
          _addChecklistEntry(notify: false);
        }
        if (_quill == null && _type != NoteType.checklist) {
          _quill = _createQuillController(NoteDocumentCodec.empty);
        }
        _saveState = _SaveState.saved;
      }
      _bindListeners();
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'editor_load');
      _loadError = '$error';
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _initializing = false;
        });
      }
    }
  }

  Future<void> _loadAttachments() async {
    if (_noteId == null) {
      return;
    }
    try {
      final AttachmentRepository repository = await ref.read(
        attachmentRepositoryProvider.future,
      );
      final List<Attachment> attachments = await repository.listForNote(
        _noteId!,
      );
      if (mounted) {
        setState(() => _attachments = attachments);
      }
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'editor_attachments');
    }
  }

  Future<void> _resolveCustomBackground() async {
    if (_customBackgroundId == null) {
      _customBackgroundPath = null;
      return;
    }
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final rows = await bootstrap.database.db.query(
        'custom_backgrounds',
        columns: <String>['local_path', 'color', 'dark_variant'],
        where: 'id = ?',
        whereArgs: <Object?>[_customBackgroundId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final Map<String, Object?> row = rows.first;
        final String? path = row['local_path'] as String?;
        _customBackgroundPath = path == null
            ? null
            : bootstrap.paths.resolve(path);
        final String? color = row['color'] as String?;
        _customBackgroundTint = color == null ? null : colorFromHex(color);
        _customBackgroundDark = (row['dark_variant'] as num?)?.toInt() == 1;
      }
    } on Object {
      _customBackgroundPath = null;
    }
  }

  Future<void> _applyDraft(EditorDraft draft) async {
    _noteId = draft.noteId;
    _type = draft.noteType;
    _categoryId = draft.categoryId;
    _title.text = draft.title;
    if (draft.noteType == NoteType.checklist) {
      _loadChecklistFromDelta(draft.contentDelta);
    } else {
      _quill = _createQuillController(draft.contentDelta);
    }
  }

  QuillController _createQuillController(String deltaJson) {
    Document document;
    try {
      document = Document.fromJson(NoteDocumentCodec.decodeOps(deltaJson));
    } on Object {
      document = Document.fromJson(NoteDocumentCodec.decodeOps(null));
    }
    return QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  void _bindListeners() {
    _title.removeListener(_markDirty);
    _title.addListener(_markDirty);
    final QuillController? quill = _quill;
    if (quill != null) {
      _quillChanges?.cancel();
      _quillChanges = quill.document.changes.listen((DocChange change) {
        _markDirty();
      });
    }
  }

  void _replaceQuill(String deltaJson) {
    _quillChanges?.cancel();
    final QuillController? old = _quill;
    _quill = _createQuillController(deltaJson);
    _quillChanges = _quill!.document.changes.listen((DocChange change) {
      _markDirty();
    });
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void _loadChecklistFromDelta(String deltaJson) {
    final List<ChecklistItem> items = NoteDocumentCodec.checklistItems(
      deltaJson,
      fallbackToLines: true,
    );
    for (final _ChecklistEntry entry in _checklist) {
      entry.dispose();
    }
    _checklist.clear();
    for (final ChecklistItem item in items) {
      _checklist.add(
        _ChecklistEntry(
          key: _nextChecklistKey++,
          text: item.text,
          checked: item.checked,
          indent: item.indent,
        ),
      );
    }
    if (_checklist.isEmpty) {
      _addChecklistEntry(notify: false);
    }
  }

  _ChecklistEntry _addChecklistEntry({bool notify = true, int? at}) {
    final _ChecklistEntry entry = _ChecklistEntry(
      key: _nextChecklistKey++,
      text: '',
      checked: false,
    );
    final insertAt = at ?? _checklist.length;
    _checklist.insert(insertAt.clamp(0, _checklist.length), entry);
    if (notify) {
      _markDirty();
      setState(() {});
    }
    return entry;
  }

  void _markDirty() {
    if (_initializing) {
      return;
    }
    if (mounted) {
      setState(() {
        _dirty = true;
        _saveState = _SaveState.dirty;
      });
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 900), () {
      unawaited(_save());
    });
  }

  String _buildDelta() {
    if (_isChecklist) {
      return NoteDocumentCodec.checklistDelta(_checklistItems());
    }
    final QuillController? quill = _quill;
    if (quill == null) {
      return NoteDocumentCodec.empty;
    }
    return NoteDocumentCodec.encodeOps(quill.document.toDelta().toJson());
  }

  String _buildPlainText() {
    if (_isChecklist) {
      return _checklist
          .map((_ChecklistEntry entry) => entry.controller.text)
          .where((String text) => text.trim().isNotEmpty)
          .join('\n');
    }
    return _quill?.document.toPlainText() ?? '';
  }

  List<ChecklistItem> _checklistItems() {
    final List<ChecklistItem> items = <ChecklistItem>[];
    for (final _ChecklistEntry entry in _checklist) {
      final String text = entry.controller.text.trim();
      if (text.isEmpty && _checklist.length > 1) {
        continue;
      }
      items.add(
        ChecklistItem(
          index: items.length,
          text: text,
          checked: entry.checked,
          indent: entry.indent,
        ),
      );
    }
    return items;
  }

  bool get _isEmpty {
    return _title.text.trim().isEmpty &&
        _buildPlainText().trim().isEmpty &&
        _attachments.isEmpty &&
        _checklist.every(
          (_ChecklistEntry entry) => entry.controller.text.trim().isEmpty,
        );
  }

  Future<int?> _ensureSaved() async {
    if (_noteId != null && !_dirty) {
      return _noteId;
    }
    final int? id = await _save(force: true);
    return id;
  }

  Future<int?> _ensureNoteForCapture() async {
    if (_noteId != null) {
      if (_dirty) {
        await _save(force: true);
      }
      return _noteId;
    }
    return _save(force: true, createEmpty: true);
  }

  Future<int?> _save({bool force = false, bool createEmpty = false}) async {
    if (_loading) {
      return _noteId;
    }
    if (!_dirty && !force) {
      return _noteId;
    }
    if (_saving) {
      _saveQueued = true;
      return _noteId;
    }
    if (_noteId == null && _isEmpty && !createEmpty) {
      return null;
    }
    _saving = true;
    _debounce?.cancel();
    if (mounted) {
      setState(() => _saveState = _SaveState.saving);
    }
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final String title = _title.text.trim();
      final String delta = _buildDelta();
      if (_noteId == null) {
        await bootstrap.drafts.save(
          EditorDraft(
            title: title,
            contentDelta: delta,
            noteType: _type,
            savedAt: DateTime.now().toUtc(),
            categoryId: _categoryId,
          ),
        );
        final int id = await bootstrap.notes.create(
          NewNote(
            title: title,
            contentDelta: delta,
            plainText: _buildPlainText(),
            noteType: _type,
            categoryId: _categoryId,
            fontKey: _fontKey,
            fontSize: _fontSize,
            lineHeight: _lineHeight,
            textAlign: _textAlign,
            backgroundId: _backgroundId,
            customBackgroundId: _customBackgroundId,
            stickyColor: _stickyColor,
            createdAt: widget.initialCreatedAt,
          ),
        );
        _noteId = id;
        if (_tagIds.isNotEmpty) {
          await bootstrap.notes.setTags(id, _tagIds);
        } else {
          await bootstrap.notes.setTags(id, const <int>[]);
        }
        await bootstrap.drafts.clear();
      } else {
        await bootstrap.notes.updateContent(
          _noteId!,
          title: title,
          contentDelta: delta,
          noteType: _type,
        );
        await bootstrap.notes.updatePresentation(
          _noteId!,
          fontKey: _fontKey,
          fontSize: _fontSize,
          lineHeight: _lineHeight,
          textAlign: _textAlign,
          backgroundId: _backgroundId,
          customBackgroundId: _customBackgroundId,
          stickyColor: _stickyColor,
          clearBackground: _backgroundId == null,
          clearCustomBackground: _customBackgroundId == null,
          clearStickyColor: _stickyColor == null,
        );
        await bootstrap.notes.setTags(_noteId!, _tagIds);
      }
      final Note? fresh = await bootstrap.notes.byId(_noteId!);
      if (fresh != null) {
        _tags = fresh.tags;
      }
      _dirty = false;
      if (mounted) {
        setState(() => _saveState = _SaveState.saved);
      }
      refreshNoteSurfaces(ref, noteId: _noteId);
      return _noteId;
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'editor_save');
      if (mounted) {
        setState(() => _saveState = _SaveState.error);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).editorSaveError),
            ),
          );
      }
      return _noteId;
    } finally {
      _saving = false;
      if (_saveQueued) {
        _saveQueued = false;
        unawaited(_save());
      }
    }
  }

  Future<void> _close() async {
    if (_closing) {
      return;
    }
    _closing = true;
    final bool wasEmpty = _noteId == null && _isEmpty;
    if (!wasEmpty) {
      await _save(force: true);
    } else {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.drafts.clear();
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _convert(NoteType target) async {
    if (target == _type) {
      return;
    }
    final String plain = _buildPlainText();
    final String delta = switch (target) {
      NoteType.checklist => NoteDocumentCodec.textToChecklistDelta(plain),
      NoteType.rich || NoteType.text => NoteDocumentCodec.textDelta(plain),
      NoteType.drawing => _buildDelta(),
    };
    setState(() {
      _type = target;
      if (target == NoteType.checklist) {
        _loadChecklistFromDelta(delta);
      } else {
        _replaceQuill(delta);
      }
      _saveState = _SaveState.dirty;
      _dirty = true;
    });
    _markDirty();
  }

  Future<void> _chooseCategory() async {
    final CategoryChoice? choice = await showCategoryPickerDialog(
      context,
      selectedId: _categoryId,
    );
    if (choice == null) {
      return;
    }
    setState(() {
      _categoryId = choice.categoryId;
      _categoryName = choice.name;
      _categoryColor = choice.colorHex == null
          ? null
          : colorFromHex(choice.colorHex!);
    });
    _markDirty();
    if (_noteId != null) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.setCategory(_noteId!, choice.categoryId);
      refreshNoteSurfaces(ref, noteId: _noteId);
    }
  }

  Future<void> _chooseTags() async {
    final Set<int>? selection = await showTagPickerDialog(
      context,
      selected: _tagIds,
    );
    if (selection == null) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final List<Tag> allTags = await bootstrap.tags.list();
    if (!mounted) {
      return;
    }
    setState(() {
      _tagIds = selection;
      _tags = allTags
          .where((Tag tag) => selection.contains(tag.id))
          .toList(growable: false);
    });
    _markDirty();
    if (_noteId != null) {
      await bootstrap.notes.setTags(_noteId!, selection);
      final Note? fresh = await bootstrap.notes.byId(_noteId!);
      if (fresh != null && mounted) {
        setState(() => _tags = fresh.tags);
      }
      refreshNoteSurfaces(ref, noteId: _noteId);
    }
  }

  Future<String?> _attachmentPath(Attachment attachment) async {
    if (attachment.localPath == null) {
      return null;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    return bootstrap.paths.resolve(attachment.localPath!);
  }

  Future<void> _openAttachment(Attachment attachment) async {
    final String? path = await _attachmentPath(attachment);
    if (path == null || !mounted) {
      return;
    }
    if (attachment.kind == 'audio') {
      await showAudioPlayerSheet(
        context,
        path: path,
        title: attachment.name ?? 'Voice note',
        onDelete: () => _deleteAttachment(attachment),
      );
      return;
    }
    if (attachment.kind == 'image' || attachment.kind == 'drawing') {
      await showImagePreview(
        context,
        path: path,
        title: attachment.name ?? 'Attachment',
      );
      return;
    }
    try {
      await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
    } on Object {
      // No external handler is available.
    }
  }

  Future<void> _deleteAttachment(Attachment attachment) async {
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    await repository.remove(attachment.id);
    await _loadAttachments();
    refreshNoteSurfaces(ref, noteId: _noteId);
  }

  void _insertText(String text) {
    if (text.isEmpty) {
      return;
    }
    if (_isChecklist) {
      final List<String> lines = text
          .split('\n')
          .where((String line) => line.trim().isNotEmpty)
          .toList(growable: false);
      setState(() {
        for (final String line in lines) {
          final _ChecklistEntry entry = _addChecklistEntry(notify: false);
          entry.controller.text = line.trim();
        }
      });
      _markDirty();
      return;
    }
    final QuillController? quill = _quill;
    if (quill == null) {
      return;
    }
    final TextSelection selection = quill.selection;
    final int index = selection.isValid
        ? selection.start
        : quill.document.length - 1;
    final int remove = selection.isValid ? selection.end - selection.start : 0;
    quill.replaceText(index, remove, text, null);
    _markDirty();
  }

  void _insertImage(String path) {
    final QuillController? quill = _quill;
    if (quill == null) {
      return;
    }
    final TextSelection selection = quill.selection;
    final int index = selection.isValid
        ? selection.start
        : quill.document.length - 1;
    final int remove = selection.isValid ? selection.end - selection.start : 0;
    quill.replaceText(index, remove, BlockEmbed.image(path), null);
    quill.replaceText(index + 1, 0, '\n', null);
    _markDirty();
  }

  Future<void> _captureImage() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take a photo'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.camera),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !mounted) {
      return;
    }
    final XFile? file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 3200,
      imageQuality: 94,
    );
    if (file == null || !mounted) {
      return;
    }
    final EditedImageResult? edited = await Navigator.of(context)
        .push<EditedImageResult>(
          MaterialPageRoute<EditedImageResult>(
            builder: (_) => ImageEditorScreen(imagePath: file.path),
          ),
        );
    if (edited == null || !mounted) {
      return;
    }
    final int? noteId = await _ensureNoteForCapture();
    if (noteId == null || !mounted) {
      return;
    }
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    final Attachment attachment = await repository.importBytes(
      noteId: noteId,
      bytes: edited.image.bytes,
      kind: 'image',
      name: file.name.isEmpty ? 'Photo' : file.name,
      extension: edited.image.extension,
      mimeType: 'image/${edited.image.extension}',
    );
    final String? path = await _attachmentPath(attachment);
    if (path != null) {
      _insertImage(path);
    }
    await _loadAttachments();
    refreshNoteSurfaces(ref, noteId: noteId);
  }

  Future<void> _captureDrawing() async {
    final DrawingResult? result = await openDrawingStudio(context);
    if (result == null || !mounted) {
      return;
    }
    final int? noteId = await _ensureNoteForCapture();
    if (noteId == null || !mounted) {
      return;
    }
    final DrawingRepository repository = await ref.read(
      drawingRepositoryProvider.future,
    );
    final SavedDrawing saved = await repository.save(
      noteId: noteId,
      document: result.document,
      pngBytes: result.pngBytes,
    );
    final String? path = await _attachmentPath(saved.attachment);
    if (path != null) {
      _insertImage(path);
    }
    await _loadAttachments();
    refreshNoteSurfaces(ref, noteId: noteId);
  }

  Future<void> _captureAudio() async {
    final RecordedAudio? recorded = await showAudioRecorderSheet(context);
    if (recorded == null || !mounted) {
      return;
    }
    final int? noteId = await _ensureNoteForCapture();
    if (noteId == null || !mounted) {
      return;
    }
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    await repository.importFile(
      noteId: noteId,
      sourcePath: recorded.path,
      kind: 'audio',
      name:
          'Voice note ${DateTime.now().toLocal().toIso8601String().substring(11, 16)}',
      mimeType: 'audio/mp4',
      processImage: false,
    );
    await _loadAttachments();
    refreshNoteSurfaces(ref, noteId: noteId);
  }

  Future<void> _captureSpeech() async {
    final String? text = await showSpeechToTextSheet(context);
    if (text != null && mounted) {
      _insertText(text);
    }
  }

  Future<void> _captureFile() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      dialogTitle: 'Attach files',
    );
    if (files.isEmpty || !mounted) {
      return;
    }
    final int? noteId = await _ensureNoteForCapture();
    if (noteId == null || !mounted) {
      return;
    }
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    for (final PlatformFile file in files) {
      final String? path = file.path;
      if (path == null) {
        continue;
      }
      final String extension = (file.extension ?? '').toLowerCase();
      final String kind = switch (extension) {
        'png' || 'jpg' || 'jpeg' || 'webp' || 'gif' || 'heic' => 'image',
        'm4a' || 'mp3' || 'wav' || 'ogg' || 'aac' => 'audio',
        'pdf' => 'pdf',
        _ => 'file',
      };
      final Attachment attachment = await repository.importFile(
        noteId: noteId,
        sourcePath: path,
        kind: kind,
        name: file.name,
        processImage: kind == 'image',
      );
      if (kind == 'image' && !_isChecklist) {
        final String? local = await _attachmentPath(attachment);
        if (local != null) {
          _insertImage(local);
        }
      }
    }
    await _loadAttachments();
    refreshNoteSurfaces(ref, noteId: noteId);
  }

  Future<void> _captureEmoji() async {
    final String? glyph = await showEmojiPickerSheet(context);
    if (glyph != null && mounted) {
      _insertText(glyph);
    }
  }

  Future<void> _chooseTextColor() async {
    final Color? current = _currentAttributeColor(Attribute.color.key);
    final ColorPickerResult? result = await showColorPickerSheet(
      context,
      title: 'Text color',
      selected: current,
    );
    if (result == null || !mounted) {
      return;
    }
    final QuillController? quill = _quill;
    if (quill == null) {
      return;
    }
    quill.formatSelection(
      result.reset
          ? Attribute.fromKeyValue(Attribute.color.key, null)
          : Attribute.fromKeyValue(
              Attribute.color.key,
              AppPalette.hex(result.color),
            ),
    );
    _markDirty();
  }

  Future<void> _chooseHighlight() async {
    final Color? current = _currentAttributeColor(Attribute.background.key);
    final ColorPickerResult? result = await showColorPickerSheet(
      context,
      title: 'Highlight color',
      selected: current,
    );
    if (result == null || !mounted) {
      return;
    }
    final QuillController? quill = _quill;
    if (quill == null) {
      return;
    }
    quill.formatSelection(
      result.reset
          ? Attribute.fromKeyValue(Attribute.background.key, null)
          : Attribute.fromKeyValue(
              Attribute.background.key,
              AppPalette.hex(result.color),
            ),
    );
    _markDirty();
  }

  Color? _currentAttributeColor(String key) {
    final QuillController? quill = _quill;
    if (quill == null || !quill.selection.isValid) {
      return null;
    }
    final Map<String, Attribute<Object?>> attributes = quill
        .getSelectionStyle()
        .attributes;
    final Object? value = attributes[key]?.value;
    if (value is! String) {
      return null;
    }
    try {
      return colorFromHex(value);
    } on Object {
      return null;
    }
  }

  Future<void> _chooseTypography() async {
    final TypographySelection? result = await showTypographySheet(
      context,
      fontKey: _fontKey,
      fontSize: _fontSize,
      lineHeight: _lineHeight,
      textAlign: _textAlign,
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _fontKey = result.fontKey;
      _fontSize = result.fontSize;
      _lineHeight = result.lineHeight;
      _textAlign = result.textAlign;
      _dirty = true;
    });
    if (_noteId != null) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.updatePresentation(
        _noteId!,
        fontKey: _fontKey,
        fontSize: _fontSize,
        lineHeight: _lineHeight,
        textAlign: _textAlign,
      );
    }
  }

  Future<void> _chooseBackground() async {
    final BackgroundChoice? choice = await Navigator.of(context)
        .push<BackgroundChoice>(
          MaterialPageRoute<BackgroundChoice>(
            builder: (_) => BackgroundGalleryScreen(
              selectedId: _backgroundId,
              selectedCustomId: _customBackgroundId,
            ),
          ),
        );
    if (choice == null || !mounted) {
      return;
    }
    String? customPath;
    if (choice.custom != null) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      customPath = bootstrap.paths.resolve(choice.custom!.localPath);
    }
    setState(() {
      if (choice.clear) {
        _backgroundId = null;
        _customBackgroundId = null;
        _customBackgroundPath = null;
        _customBackgroundTint = null;
        _customBackgroundDark = false;
      } else if (choice.custom != null) {
        _backgroundId = null;
        _customBackgroundId = choice.custom!.id;
        _customBackgroundPath = customPath;
        _customBackgroundTint = choice.custom!.color;
        _customBackgroundDark = choice.custom!.darkVariant;
      } else {
        _backgroundId = choice.builtIn!.id;
        _customBackgroundId = null;
        _customBackgroundPath = null;
        _customBackgroundTint = null;
        _customBackgroundDark = false;
      }
      _dirty = true;
      _saveState = _SaveState.dirty;
    });
    if (_noteId != null) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.updatePresentation(
        _noteId!,
        backgroundId: _backgroundId,
        customBackgroundId: _customBackgroundId,
        clearBackground: _backgroundId == null,
        clearCustomBackground: _customBackgroundId == null,
      );
      refreshNoteSurfaces(ref, noteId: _noteId);
    }
  }

  Future<void> _showTemplatePicker() async {
    final NoteTemplate? template = await showModalBottomSheet<NoteTemplate>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Insert template',
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    for (final String category
                        in TemplateCatalog.categories) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.xs,
                        ),
                        child: Text(
                          category.toUpperCase(),
                          style: Theme.of(sheetContext).textTheme.labelSmall,
                        ),
                      ),
                      for (final NoteTemplate template
                          in TemplateCatalog.byCategory(category))
                        ListTile(
                          leading: const Icon(Icons.article_outlined),
                          title: Text(template.name),
                          subtitle: Text(
                            template.plainText.split('\n').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => Navigator.of(sheetContext).pop(template),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    if (template == null || !mounted) {
      return;
    }
    if (_isChecklist) {
      _insertText(template.plainText);
      return;
    }
    final List<Map<String, Object?>> current = NoteDocumentCodec.decodeOps(
      _buildDelta(),
    );
    final List<Map<String, Object?>> extra = NoteDocumentCodec.decodeOps(
      template.contentDelta,
    );
    _replaceQuill(jsonEncode(<Map<String, Object?>>[...current, ...extra]));
    _markDirty();
  }

  Future<void> _openOptions() async {
    final int? id = await _ensureSaved();
    if (id == null || !mounted) {
      return;
    }
    await showNoteOptionsSheet(context: context, noteId: id);
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final Note? fresh = await bootstrap.notes.byId(id);
    if (fresh != null && mounted) {
      setState(() {
        _categoryId = fresh.categoryId;
        _categoryName = fresh.categoryName;
        _categoryColor = fresh.categoryColor;
        _tags = fresh.tags;
        _tagIds = fresh.tags.map((Tag tag) => tag.id).toSet();
        _title.text = fresh.title;
      });
    }
  }

  void _pushChecklistUndo() {
    _checklistUndo.add(_ChecklistSnapshot.capture(_checklist));
    if (_checklistUndo.length > 50) {
      _checklistUndo.removeAt(0);
    }
    _checklistRedo.clear();
  }

  void _restoreChecklistSnapshot(_ChecklistSnapshot snapshot) {
    for (final _ChecklistEntry entry in _checklist) {
      entry.dispose();
    }
    _checklist.clear();
    for (final _ChecklistEntry entry in snapshot.restore(
      () => _nextChecklistKey++,
    )) {
      _checklist.add(entry);
    }
    if (_checklist.isEmpty) {
      _addChecklistEntry(notify: false);
    }
  }

  void _undoChecklist() {
    if (_checklistUndo.isEmpty) {
      return;
    }
    _checklistRedo.add(_ChecklistSnapshot.capture(_checklist));
    final _ChecklistSnapshot snapshot = _checklistUndo.removeLast();
    setState(() => _restoreChecklistSnapshot(snapshot));
    _markDirty();
  }

  void _redoChecklist() {
    if (_checklistRedo.isEmpty) {
      return;
    }
    _checklistUndo.add(_ChecklistSnapshot.capture(_checklist));
    final _ChecklistSnapshot snapshot = _checklistRedo.removeLast();
    setState(() => _restoreChecklistSnapshot(snapshot));
    _markDirty();
  }

  Future<void> _toggleEntry(_ChecklistEntry entry) async {
    _pushChecklistUndo();
    setState(() => entry.checked = !entry.checked);
    _markDirty();
  }

  Future<void> _removeEntry(_ChecklistEntry entry) async {
    _pushChecklistUndo();
    setState(() {
      _checklist.remove(entry);
      entry.dispose();
      if (_checklist.isEmpty) {
        _addChecklistEntry(notify: false);
      }
    });
    _markDirty();
  }

  Future<void> _indentEntry(_ChecklistEntry entry, int delta) async {
    _pushChecklistUndo();
    setState(() {
      entry.indent = (entry.indent + delta).clamp(0, 5);
    });
    _markDirty();
  }

  Future<void> _reorderChecklist(int oldIndex, int newIndex) async {
    _pushChecklistUndo();
    setState(() {
      final _ChecklistEntry entry = _checklist.removeAt(oldIndex);
      _checklist.insert(newIndex, entry);
    });
    _markDirty();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const LoadingState(message: 'Opening the editor…'),
      );
    }
    if (_lockedBlocked) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: _blockedCategoryId == null
              ? l10n.editorLockedTitle
              : 'Locked category',
          message: _blockedCategoryId == null
              ? l10n.editorLockedBody
              : 'This note belongs to a locked category. Unlock the category to edit it.',
          action: FilledButton.icon(
            onPressed: () async {
              final int? id = _noteId;
              if (id == null) {
                return;
              }
              final int? categoryId = _blockedCategoryId;
              final bool ok = categoryId == null
                  ? await unlockNoteForSession(context, ref, id)
                  : await unlockCategoryForSession(context, ref, categoryId);
              if (!ok || !mounted) {
                return;
              }
              setState(() {
                _lockedBlocked = false;
                _blockedCategoryId = null;
                _loading = true;
              });
              await _load();
            },
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: Text(
              _blockedCategoryId == null ? 'Unlock note' : 'Unlock category',
            ),
          ),
        ),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: 'This note could not be opened.',
          onRetry: () {
            setState(() {
              _loading = true;
              _loadError = null;
            });
            _load();
          },
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        unawaited(_close());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.commonBack,
            onPressed: _close,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            _type == NoteType.checklist
                ? l10n.captureChecklist
                : l10n.commonNote,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          actions: <Widget>[
            IconButton(
              tooltip: _type == NoteType.checklist
                  ? 'Convert to rich text'
                  : 'Convert to checklist',
              onPressed: () => _convert(
                _type == NoteType.checklist
                    ? NoteType.rich
                    : NoteType.checklist,
              ),
              icon: Icon(
                _type == NoteType.checklist
                    ? Icons.notes_rounded
                    : Icons.checklist_rounded,
              ),
            ),
            IconButton(
              tooltip: l10n.noteOptionsTitle,
              onPressed: _openOptions,
              icon: const Icon(Icons.more_horiz_rounded),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          top: false,
          child: _paperBackground(
            Column(
              children: <Widget>[
                _MetadataBar(
                  categoryId: _categoryId,
                  categoryName: _categoryName,
                  categoryColor: _categoryColor,
                  tags: _tags,
                  onCategory: _chooseCategory,
                  onTags: _chooseTags,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    0,
                  ),
                  child: TextField(
                    controller: _title,
                    focusNode: _titleFocus,
                    autofocus: widget.noteId == null && !_isChecklist,
                    textCapitalization: TextCapitalization.sentences,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: _paperTextColor(context),
                      height: 1.25,
                      fontFamily: NoteFontCatalog.byKey(_fontKey).family,
                    ),
                    maxLines: null,
                    decoration: InputDecoration(
                      hintText: l10n.editorTitleHint,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                    ),
                  ),
                ),
                Divider(
                  color: context.colors.outlineVariant,
                  indent: AppSpacing.lg,
                  endIndent: AppSpacing.lg,
                ),
                _CaptureToolbar(
                  order: _toolbarOrder,
                  isChecklist: _isChecklist,
                  onImage: _captureImage,
                  onDrawing: _captureDrawing,
                  onAudio: _captureAudio,
                  onFile: _captureFile,
                  onSpeech: _captureSpeech,
                  onEmoji: _captureEmoji,
                  onColor: _chooseTextColor,
                  onHighlight: _chooseHighlight,
                  onTypography: _chooseTypography,
                  onBackground: _chooseBackground,
                  onTemplate: _showTemplatePicker,
                ),
                Expanded(child: _buildEditor(l10n)),
                if (_attachments.isNotEmpty)
                  AttachmentStrip(
                    attachments: _attachments,
                    pathFor: (Attachment attachment) {
                      if (attachment.localPath == null) {
                        return '';
                      }
                      return ref
                              .read(appBootstrapProvider)
                              .valueOrNull
                              ?.paths
                              .resolve(attachment.localPath!) ??
                          '';
                    },
                    onOpen: _openAttachment,
                    onDelete: _deleteAttachment,
                  ),
                _EditorStatusBar(
                  state: _saveState,
                  wordCount: _wordCount,
                  characterCount: _characterCount,
                  checklistDone: _checklistDone,
                  checklistTotal: _checklistTotal,
                  l10n: l10n,
                  showChecklistUndo: _isChecklist,
                  canUndo: _isChecklist
                      ? _checklistUndo.isNotEmpty
                      : (_quill?.hasUndo ?? false),
                  canRedo: _isChecklist
                      ? _checklistRedo.isNotEmpty
                      : (_quill?.hasRedo ?? false),
                  onUndo: _isChecklist
                      ? _undoChecklist
                      : () {
                          _quill?.undo();
                          _markDirty();
                        },
                  onRedo: _isChecklist
                      ? _redoChecklist
                      : () {
                          _quill?.redo();
                          _markDirty();
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paperBackground(Widget child) {
    final NoteBackground? background = NoteBackgroundCatalog.byId(
      _backgroundId,
    );
    if (_customBackgroundPath != null) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.file(
            File(_customBackgroundPath!),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                ColoredBox(color: context.colors.background),
          ),
          if (_customBackgroundTint != null && _customBackgroundTint!.a > 0)
            ColoredBox(color: _customBackgroundTint!),
          if (_customBackgroundDark) const ColoredBox(color: Color(0x55000000)),
          child,
        ],
      );
    }
    if (background != null) {
      return NoteBackgroundCanvas(background: background, child: child);
    }
    return ColoredBox(color: context.colors.background, child: child);
  }

  Color _paperTextColor(BuildContext context) {
    if (_customBackgroundPath != null) {
      return Colors.white;
    }
    final NoteBackground? background = NoteBackgroundCatalog.byId(
      _backgroundId,
    );
    if (background != null && background.startColor.computeLuminance() < 0.42) {
      return Colors.white;
    }
    return context.colors.textPrimary;
  }

  DefaultStyles _quillStyles(BuildContext context) {
    final TextStyle base = NoteFontCatalog.byKey(
      _fontKey,
    ).styleFor(_fontSize, color: _paperTextColor(context), height: _lineHeight);
    DefaultTextBlockStyle block(TextStyle style) => DefaultTextBlockStyle(
      style,
      const HorizontalSpacing(0, 0),
      const VerticalSpacing(6, 0),
      const VerticalSpacing(0, 0),
      null,
    );
    return DefaultStyles(
      paragraph: block(base),
      h1: block(
        base.copyWith(fontSize: _fontSize * 1.9, fontWeight: FontWeight.w700),
      ),
      h2: block(
        base.copyWith(fontSize: _fontSize * 1.5, fontWeight: FontWeight.w700),
      ),
      h3: block(
        base.copyWith(fontSize: _fontSize * 1.25, fontWeight: FontWeight.w600),
      ),
      lineHeightNormal: block(base.copyWith(height: 1)),
      lineHeightTight: block(base.copyWith(height: 0.8)),
      lineHeightOneAndHalf: block(base.copyWith(height: 1.5)),
      lineHeightDouble: block(base.copyWith(height: 2)),
      bold: base.copyWith(fontWeight: FontWeight.w700),
      italic: base.copyWith(fontStyle: FontStyle.italic),
      underline: base.copyWith(decoration: TextDecoration.underline),
      strikeThrough: base.copyWith(decoration: TextDecoration.lineThrough),
      sizeSmall: base.copyWith(fontSize: 10),
      sizeLarge: base.copyWith(fontSize: 18),
      sizeHuge: base.copyWith(fontSize: 24),
    );
  }

  Widget _buildEditor(AppLocalizations l10n) {
    if (_isChecklist) {
      return _buildChecklist(l10n);
    }
    final QuillController? quill = _quill;
    if (quill == null) {
      return const SizedBox.shrink();
    }
    return Column(
      children: <Widget>[
        QuillSimpleToolbar(
          controller: quill,
          config: QuillSimpleToolbarConfig(
            multiRowsDisplay: false,
            showFontFamily: false,
            showFontSize: false,
            showSmallButton: false,
            showColorButton: false,
            showBackgroundColorButton: false,
            showSubscript: false,
            showSuperscript: false,
            showSearchButton: false,
            showInlineCode: false,
            showCodeBlock: false,
            showDirection: false,
            showUndo: false,
            showRedo: false,
            showClearFormat: true,
            showHeaderStyle: true,
            showListNumbers: true,
            showListBullets: true,
            showListCheck: true,
            showQuote: true,
            showIndent: true,
            showLink: true,
            showAlignmentButtons: true,
            color: context.colors.surfaceLow,
            sectionDividerColor: context.colors.outlineVariant,
          ),
        ),
        Expanded(
          child: QuillEditor.basic(
            controller: quill,
            config: QuillEditorConfig(
              placeholder: l10n.editorBodyHint,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              autoFocus: widget.noteId == null,
              scrollable: true,
              customStyles: _quillStyles(context),
              embedBuilders: const <EmbedBuilder>[LocalImageEmbedBuilder()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChecklist(AppLocalizations l10n) {
    return Column(
      children: <Widget>[
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            itemCount: _checklist.length,
            onReorderItem: _reorderChecklist,
            itemBuilder: (BuildContext context, int index) {
              final _ChecklistEntry entry = _checklist[index];
              return Padding(
                key: ValueKey<int>(entry.key),
                padding: EdgeInsets.only(
                  left: entry.indent * 20,
                  bottom: AppSpacing.xs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Checkbox(
                      value: entry.checked,
                      onChanged: (_) => _toggleEntry(entry),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: entry.controller,
                        style: NoteFontCatalog.byKey(_fontKey)
                            .styleFor(
                              _fontSize,
                              color: entry.checked
                                  ? _paperTextColor(
                                      context,
                                    ).withValues(alpha: 0.55)
                                  : _paperTextColor(context),
                              height: _lineHeight,
                            )
                            .copyWith(
                              decoration: entry.checked
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _markDirty(),
                        onSubmitted: (_) {
                          final int at = _checklist.indexOf(entry) + 1;
                          _pushChecklistUndo();
                          _addChecklistEntry(at: at);
                        },
                        decoration: InputDecoration(
                          hintText: l10n.editorChecklistHint,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: l10n.commonMore,
                      icon: const Icon(Icons.more_vert_rounded, size: 20),
                      onSelected: (String value) {
                        switch (value) {
                          case 'indent':
                            _indentEntry(entry, 1);
                          case 'outdent':
                            _indentEntry(entry, -1);
                          case 'delete':
                            _removeEntry(entry);
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'indent',
                              child: Text(l10n.editorIndentItem),
                            ),
                            PopupMenuItem<String>(
                              value: 'outdent',
                              child: Text(l10n.editorOutdentItem),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text(l10n.editorDeleteItem),
                            ),
                          ],
                    ),
                    ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.md,
                        ),
                        child: Icon(
                          Icons.drag_handle_rounded,
                          color: context.colors.textHint,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                _pushChecklistUndo();
                final _ChecklistEntry entry = _addChecklistEntry();
                setState(() {});
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  entry.controller.selection = TextSelection.collapsed(
                    offset: entry.controller.text.length,
                  );
                });
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(l10n.editorAddItem),
            ),
          ),
        ),
      ],
    );
  }

  int get _wordCount {
    final String text = _isChecklist
        ? _checklist.map((e) => e.controller.text).join(' ')
        : (_quill?.document.toPlainText() ?? '');
    return text
        .split(RegExp(r'\s+'))
        .where((String word) => word.trim().isNotEmpty)
        .length;
  }

  int get _characterCount {
    final String text = _isChecklist
        ? _checklist.map((e) => e.controller.text).join('')
        : (_quill?.document.toPlainText() ?? '');
    return text.replaceAll('\n', '').length;
  }

  int get _checklistTotal =>
      _checklist.where((e) => e.controller.text.trim().isNotEmpty).length;

  int get _checklistDone => _checklist
      .where((e) => e.controller.text.trim().isNotEmpty && e.checked)
      .length;
}

class _MetadataBar extends StatelessWidget {
  const _MetadataBar({
    required this.categoryId,
    required this.categoryName,
    required this.categoryColor,
    required this.tags,
    required this.onCategory,
    required this.onTags,
  });

  final int? categoryId;
  final String? categoryName;
  final Color? categoryColor;
  final List<Tag> tags;
  final VoidCallback onCategory;
  final VoidCallback onTags;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          ActionChip(
            avatar: CategoryDot(
              color: categoryColor ?? context.colors.textHint,
              size: 8,
            ),
            label: Text(
              categoryName ?? l10n.categoriesUncategorized,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            onPressed: onCategory,
          ),
          const SizedBox(width: AppSpacing.sm),
          ActionChip(
            avatar: const Icon(Icons.sell_outlined, size: 15),
            label: Text(
              tags.isEmpty
                  ? l10n.editorAddTags
                  : tags.map((Tag tag) => '#${tag.name}').join(' '),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            onPressed: onTags,
          ),
          const SizedBox(width: AppSpacing.sm),
          if (categoryId != null)
            Icon(
              Icons.folder_open_rounded,
              size: 14,
              color: context.colors.textHint,
            ),
        ],
      ),
    );
  }
}

class _EditorStatusBar extends StatelessWidget {
  const _EditorStatusBar({
    required this.state,
    required this.wordCount,
    required this.characterCount,
    required this.checklistDone,
    required this.checklistTotal,
    required this.l10n,
    required this.showChecklistUndo,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
  });

  final _SaveState state;
  final int wordCount;
  final int characterCount;
  final int checklistDone;
  final int checklistTotal;
  final AppLocalizations l10n;
  final bool showChecklistUndo;
  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final ({IconData icon, String text, Color color}) status = switch (state) {
      _SaveState.saved => (
        icon: Icons.cloud_done_outlined,
        text: l10n.editorSaved,
        color: colors.success,
      ),
      _SaveState.dirty => (
        icon: Icons.edit_note_rounded,
        text: l10n.editorUnsaved,
        color: colors.textTertiary,
      ),
      _SaveState.saving => (
        icon: Icons.sync_rounded,
        text: l10n.editorSaving,
        color: colors.primary,
      ),
      _SaveState.error => (
        icon: Icons.error_outline_rounded,
        text: l10n.editorSaveError,
        color: colors.error,
      ),
    };

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.sm,
        top: AppSpacing.xs,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Icon(status.icon, size: 15, color: status.color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              status.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: status.color,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            showChecklistUndo && checklistTotal > 0
                ? l10n.editorChecklistProgress(checklistDone, checklistTotal)
                : l10n.editorWordCount(wordCount),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textTertiary,
              letterSpacing: 0,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: l10n.commonUndo,
            onPressed: canUndo ? onUndo : null,
            icon: const Icon(Icons.undo_rounded, size: 20),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: l10n.commonRedo,
            onPressed: canRedo ? onRedo : null,
            icon: const Icon(Icons.redo_rounded, size: 20),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ChecklistEntry {
  _ChecklistEntry({
    required this.key,
    required String text,
    required this.checked,
    this.indent = 0,
  }) : controller = TextEditingController(text: text);

  final int key;
  final TextEditingController controller;
  bool checked;
  int indent;

  void dispose() => controller.dispose();
}

class _ChecklistSnapshot {
  _ChecklistSnapshot(this.items);

  factory _ChecklistSnapshot.capture(List<_ChecklistEntry> entries) {
    return _ChecklistSnapshot(<_ChecklistValue>[
      for (final _ChecklistEntry entry in entries)
        _ChecklistValue(
          text: entry.controller.text,
          checked: entry.checked,
          indent: entry.indent,
        ),
    ]);
  }

  final List<_ChecklistValue> items;

  List<_ChecklistEntry> restore(int Function() nextKey) {
    return <_ChecklistEntry>[
      for (final _ChecklistValue item in items)
        _ChecklistEntry(
          key: nextKey(),
          text: item.text,
          checked: item.checked,
          indent: item.indent,
        ),
    ];
  }
}

class _ChecklistValue {
  const _ChecklistValue({
    required this.text,
    required this.checked,
    required this.indent,
  });

  final String text;
  final bool checked;
  final int indent;
}

class _CaptureToolbar extends StatelessWidget {
  const _CaptureToolbar({
    required this.order,
    required this.isChecklist,
    required this.onImage,
    required this.onDrawing,
    required this.onAudio,
    required this.onFile,
    required this.onSpeech,
    required this.onEmoji,
    required this.onColor,
    required this.onHighlight,
    required this.onTypography,
    required this.onBackground,
    required this.onTemplate,
  });

  final List<String> order;
  final bool isChecklist;
  final VoidCallback onImage;
  final VoidCallback onDrawing;
  final VoidCallback onAudio;
  final VoidCallback onFile;
  final VoidCallback onSpeech;
  final VoidCallback onEmoji;
  final VoidCallback onColor;
  final VoidCallback onHighlight;
  final VoidCallback onTypography;
  final VoidCallback onBackground;
  final VoidCallback onTemplate;

  Widget? _action(String tool) {
    return switch (tool) {
      'image' => _ToolAction(
        icon: Icons.photo_library_outlined,
        label: 'Photo',
        onTap: onImage,
      ),
      'drawing' => _ToolAction(
        icon: Icons.brush_rounded,
        label: 'Draw',
        onTap: onDrawing,
      ),
      'audio' => _ToolAction(
        icon: Icons.mic_none_rounded,
        label: 'Voice',
        onTap: onAudio,
      ),
      'file' => _ToolAction(
        icon: Icons.attach_file_rounded,
        label: 'File',
        onTap: onFile,
      ),
      'speech' => _ToolAction(
        icon: Icons.record_voice_over_outlined,
        label: 'Speak',
        onTap: onSpeech,
      ),
      'emoji' => _ToolAction(
        icon: Icons.emoji_emotions_outlined,
        label: 'Emoji',
        onTap: onEmoji,
      ),
      'color' when !isChecklist => _ToolAction(
        icon: Icons.format_color_text_rounded,
        label: 'Color',
        onTap: onColor,
      ),
      'highlight' when !isChecklist => _ToolAction(
        icon: Icons.format_color_fill_rounded,
        label: 'Highlight',
        onTap: onHighlight,
      ),
      'typography' => _ToolAction(
        icon: Icons.text_format_rounded,
        label: 'Type',
        onTap: onTypography,
      ),
      'background' => _ToolAction(
        icon: Icons.palette_outlined,
        label: 'Paper',
        onTap: onBackground,
      ),
      'template' => _ToolAction(
        icon: Icons.article_outlined,
        label: 'Template',
        onTap: onTemplate,
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<Widget> actions = <Widget>[
      for (final String tool in order)
        if (_action(tool) case final Widget action) action,
    ];
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: colors.surfaceLow.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: actions,
      ),
    );
  }
}

class _ToolAction extends StatelessWidget {
  const _ToolAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 18, color: colors.textSecondary),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.textTertiary,
                letterSpacing: 0,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
