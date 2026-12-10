import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/settings/editor_draft_repository.dart';
import '../../core/security/lock_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/count_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/note_card.dart';
import '../capture/data/attachment_repository.dart';
import '../capture/data/capture_providers.dart';
import '../capture/data/drawing_repository.dart';
import '../capture/screens/drawing_studio_screen.dart';
import '../capture/widgets/audio_recorder_sheet.dart';
import '../categories/category_dialogs.dart';
import '../notes/note_refresh.dart';
import '../tags/tag_dialogs.dart';
import 'home_providers.dart';

/// S-03/S-04 Home shell and all-notes list.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialCapture});

  /// Used by the shortcut widget (`mynotes://home?capture=audio`).
  final String? initialCapture;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Set<int> _selected = <int>{};
  bool _captureStarted = false;

  bool get _selectionMode => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scheduleInitialCapture();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCapture != oldWidget.initialCapture) {
      _captureStarted = false;
      _scheduleInitialCapture();
    }
  }

  void _scheduleInitialCapture() {
    final String? capture = widget.initialCapture;
    if (capture == null || capture.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _captureStarted) {
        return;
      }
      _captureStarted = true;
      switch (capture) {
        case 'checklist':
          unawaited(_newNote(NoteType.checklist));
          break;
        case 'drawing':
          unawaited(_newDrawing());
          break;
        case 'audio':
          unawaited(_newAudio());
          break;
        default:
          unawaited(_newNote(NoteType.text));
      }
    });
  }

  void _select(HomeFilter filter, {required bool closeDrawer}) {
    if (closeDrawer) {
      _scaffoldKey.currentState?.closeDrawer();
    }
    setState(() => _selected.clear());
    ref.read(homePageSizeProvider.notifier).state = 100;
    ref.read(homeFilterProvider.notifier).state = filter;
  }

  void _toggleSelection(int id) {
    setState(() {
      if (!_selected.remove(id)) {
        _selected.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() => _selected.clear());
  }

  Future<void> _openNote(NoteSummary note) async {
    if (_selectionMode) {
      _toggleSelection(note.id);
      return;
    }
    await context.push('/note/${note.id}');
  }

  Future<void> _newNote(NoteType type) async {
    await context.push('/editor/new?type=${type.storage}');
  }

  Future<void> _newDrawing() async {
    final DrawingResult? result = await openDrawingStudio(context);
    if (result == null || !mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final int noteId = await bootstrap.notes.create(
      NewNote(
        title: 'Drawing',
        contentDelta: '[{"insert":"\\n"}]',
        plainText: '',
        noteType: NoteType.drawing,
        createdFrom: 'drawing',
      ),
    );
    final DrawingRepository repository = await ref.read(
      drawingRepositoryProvider.future,
    );
    await repository.save(
      noteId: noteId,
      document: result.document,
      pngBytes: result.pngBytes,
    );
    refreshNoteSurfaces(ref, noteId: noteId);
    if (mounted) {
      await context.push('/note/$noteId');
    }
  }

  Future<void> _newAudio() async {
    final RecordedAudio? recorded = await showAudioRecorderSheet(context);
    if (recorded == null || !mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final int noteId = await bootstrap.notes.create(
      NewNote(
        title: 'Voice note',
        contentDelta: '[{"insert":"\\n"}]',
        plainText: '',
        noteType: NoteType.text,
        createdFrom: 'audio',
      ),
    );
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    await repository.importFile(
      noteId: noteId,
      sourcePath: recorded.path,
      kind: 'audio',
      name: 'Voice note',
      mimeType: 'audio/mp4',
      processImage: false,
    );
    refreshNoteSurfaces(ref, noteId: noteId);
    if (mounted) {
      await context.push('/note/$noteId');
    }
  }

  Future<void> _showCapture() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    await showAppSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.homeCaptureTitle,
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.homeCaptureSubtitle,
                      style: Theme.of(sheetContext).textTheme.bodySmall
                          ?.copyWith(color: sheetContext.colors.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              IconTile(
                icon: Icons.notes_rounded,
                title: l10n.captureText,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _newNote(NoteType.text);
                },
              ),
              IconTile(
                icon: Icons.checklist_rounded,
                title: l10n.captureChecklist,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _newNote(NoteType.checklist);
                },
              ),
              IconTile(
                icon: Icons.brush_rounded,
                title: l10n.captureDrawing,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _newDrawing();
                },
              ),
              IconTile(
                icon: Icons.mic_none_rounded,
                title: l10n.captureAudio,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _newAudio();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(homeNotesProvider);
    ref.invalidate(homeCountsProvider);
    ref.invalidate(homeCategoriesProvider);
    ref.invalidate(homeTagsProvider);
    await ref.read(homeNotesProvider.future);
  }

  Future<void> _withNotes(
    Future<void> Function(List<int> ids) action, {
    String? message,
    Future<void> Function(List<int> ids)? undo,
  }) async {
    final List<int> ids = _selected.toList(growable: false);
    if (ids.isEmpty) {
      return;
    }
    await action(ids);
    if (!mounted) {
      return;
    }
    _clearSelection();
    refreshNoteSurfaces(ref);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            action: undo == null
                ? null
                : SnackBarAction(
                    label: AppLocalizations.of(context).commonUndo,
                    onPressed: () async {
                      await undo(ids);
                      if (mounted) {
                        refreshNoteSurfaces(ref);
                      }
                    },
                  ),
          ),
        );
    }
  }

  Future<void> _batchPin() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<NoteSummary> notes =
        ref.read(homeNotesProvider).valueOrNull ?? const <NoteSummary>[];
    final bool allPinned = notes
        .where((NoteSummary note) => _selected.contains(note.id))
        .every((NoteSummary note) => note.pinned);
    await _withNotes((List<int> ids) async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      for (final int id in ids) {
        await bootstrap.notes.setPinned(id, !allPinned);
      }
    }, message: allPinned ? l10n.homeNotesUnpinned : l10n.homeNotesPinned);
  }

  Future<void> _batchFavorite() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<NoteSummary> notes =
        ref.read(homeNotesProvider).valueOrNull ?? const <NoteSummary>[];
    final bool allFavorite = notes
        .where((NoteSummary note) => _selected.contains(note.id))
        .every((NoteSummary note) => note.favorite);
    await _withNotes(
      (List<int> ids) async {
        final bootstrap = await ref.read(appBootstrapProvider.future);
        for (final int id in ids) {
          await bootstrap.notes.setFavorite(id, !allFavorite);
        }
      },
      message: allFavorite
          ? l10n.homeNotesUnfavorited
          : l10n.homeNotesFavorited,
    );
  }

  Future<void> _batchArchive() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomeFilter filter = ref.read(homeFilterProvider);
    final bool archiving = filter.section != HomeSection.archive;
    await _withNotes(
      (List<int> ids) async {
        final bootstrap = await ref.read(appBootstrapProvider.future);
        await bootstrap.notes.setArchived(ids, archiving);
      },
      message: archiving ? l10n.homeNotesArchived : l10n.homeNotesUnarchived,
      undo: (List<int> ids) async {
        final bootstrap = await ref.read(appBootstrapProvider.future);
        await bootstrap.notes.setArchived(ids, !archiving);
      },
    );
  }

  Future<void> _batchTrash() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.homeTrash,
      message: l10n.noteTrashConfirm,
      confirmLabel: l10n.homeTrash,
      destructive: true,
    );
    if (!confirmed) {
      return;
    }
    await _withNotes(
      (List<int> ids) async {
        final bootstrap = await ref.read(appBootstrapProvider.future);
        await bootstrap.notes.trash(ids);
      },
      message: l10n.homeNotesTrashed,
      undo: (List<int> ids) async {
        final bootstrap = await ref.read(appBootstrapProvider.future);
        await bootstrap.notes.restore(ids);
      },
    );
  }

  Future<void> _batchRestore() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    await _withNotes((List<int> ids) async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.restore(ids);
    }, message: l10n.homeTrashRestored);
  }

  Future<void> _batchDeleteForever() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.noteDeleteForever,
      message: l10n.noteDeleteForeverConfirm,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed) {
      return;
    }
    await _withNotes((List<int> ids) async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.deleteForever(ids);
    }, message: l10n.homeNotesDeleted);
  }

  Future<void> _batchMove() async {
    final CategoryChoice? choice = await showCategoryPickerDialog(context);
    if (choice == null || !mounted) {
      return;
    }
    await _withNotes((List<int> ids) async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      for (final int id in ids) {
        await bootstrap.notes.setCategory(id, choice.categoryId);
      }
    }, message: 'Category updated');
  }

  Future<void> _batchTags() async {
    final Set<int>? tags = await showTagPickerDialog(
      context,
      selected: <int>{},
    );
    if (tags == null || tags.isEmpty || !mounted) {
      return;
    }
    await _withNotes((List<int> ids) async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      for (final int id in ids) {
        final List<Tag> existing = await bootstrap.notes.tagsForNote(id);
        await bootstrap.notes.setTags(id, <int>{
          ...existing.map((Tag tag) => tag.id),
          ...tags,
        });
      }
    }, message: 'Tags updated');
  }

  Future<void> _batchCopy() async {
    final List<NoteSummary> notes =
        ref.read(homeNotesProvider).valueOrNull ?? const <NoteSummary>[];
    final String text = notes
        .where((NoteSummary note) => _selected.contains(note.id))
        .map((NoteSummary note) => '${note.displayTitle}\n${note.plainText}')
        .join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      _clearSelection();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).commonCopied)),
        );
    }
  }

  Future<void> _confirmEmptyTrash() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.homeEmptyTrashAction,
      message: l10n.homeEmptyTrashConfirm,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.notes.emptyTrash();
    refreshNoteSurfaces(ref);
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: title,
          icon: destructive
              ? Icons.warning_amber_rounded
              : Icons.help_outline_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: dialogContext.colors.danger,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
          child: Text(message),
        );
      },
    );
    return result ?? false;
  }

  Future<void> _showSort() async {
    final HomeFilter filter = ref.read(homeFilterProvider);
    final HomePreferences prefs =
        ref.read(homePreferencesProvider).valueOrNull ??
        const HomePreferences();
    final _SortResult? result = await showAppSheet<_SortResult>(
      context: context,
      builder: (BuildContext sheetContext) {
        return _SortSheet(
          selected: prefs.sortFor(filter.sceneKey),
          ascending: prefs.ascendingFor(filter.sceneKey),
        );
      },
    );
    if (result == null || !mounted) {
      return;
    }
    final controller = ref.read(homePreferencesProvider.notifier);
    await controller.setSort(filter.sceneKey, result.sort);
    await controller.setAscending(filter.sceneKey, result.ascending);
    if (result.openReorder && mounted) {
      await _showReorder();
    }
  }

  Future<void> _showReorder() async {
    final List<NoteSummary> notes =
        ref.read(homeNotesProvider).valueOrNull ?? const <NoteSummary>[];
    if (notes.isEmpty) {
      return;
    }
    final List<int>? order = await showAppSheet<List<int>>(
      context: context,
      builder: (BuildContext sheetContext) {
        return _ReorderSheet(notes: notes);
      },
    );
    if (order == null || !mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.notes.reorder(order);
    final HomeFilter filter = ref.read(homeFilterProvider);
    await ref
        .read(homePreferencesProvider.notifier)
        .setSort(filter.sceneKey, NoteSort.custom);
    refreshNoteSurfaces(ref);
  }

  Future<void> _showViewMenu() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomePreferences prefs =
        ref.read(homePreferencesProvider).valueOrNull ??
        const HomePreferences();
    await showAppSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconTile(
                icon: Icons.view_list_rounded,
                title: l10n.homeViewList,
                dense: true,
                trailing: prefs.viewMode == NoteViewMode.list
                    ? Icon(
                        Icons.check_rounded,
                        color: sheetContext.colors.primary,
                      )
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  ref
                      .read(homePreferencesProvider.notifier)
                      .setViewMode(NoteViewMode.list);
                },
              ),
              IconTile(
                icon: Icons.grid_view_rounded,
                title: l10n.homeViewGrid,
                dense: true,
                trailing: prefs.viewMode == NoteViewMode.grid
                    ? Icon(
                        Icons.check_rounded,
                        color: sheetContext.colors.primary,
                      )
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  ref
                      .read(homePreferencesProvider.notifier)
                      .setViewMode(NoteViewMode.grid);
                },
              ),
              Divider(color: sheetContext.colors.outlineVariant),
              IconTile(
                icon: Icons.calendar_month_rounded,
                title: 'Calendar',
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/calendar');
                },
              ),
              IconTile(
                icon: Icons.alarm_rounded,
                title: 'Reminders',
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/reminders');
                },
              ),
              IconTile(
                icon: Icons.sort_rounded,
                title: l10n.homeSort,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _showSort();
                },
              ),
              IconTile(
                icon: Icons.folder_outlined,
                title: l10n.homeManageCategories,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/categories');
                },
              ),
              IconTile(
                icon: Icons.sell_outlined,
                title: l10n.homeManageTags,
                dense: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/tags');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomeFilter filter = ref.watch(homeFilterProvider);
    final HomePreferences prefs =
        ref.watch(homePreferencesProvider).valueOrNull ??
        const HomePreferences();
    final int pageSize = ref.watch(homePageSizeProvider);
    final AsyncValue<List<NoteSummary>> notesAsync = ref.watch(
      homeNotesProvider,
    );
    final List<NoteSummary> notes =
        notesAsync.valueOrNull ?? const <NoteSummary>[];
    final String title = _title(filter, l10n);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= AppSpacing.tabletBreakpoint;
        final Widget content = notesAsync.when(
          loading: () => const LoadingState(message: 'Opening your notes…'),
          error: (Object error, StackTrace stackTrace) => ErrorState(
            message: 'Your notes could not be loaded from this device.',
            onRetry: () => ref.invalidate(homeNotesProvider),
          ),
          data: (List<NoteSummary> notes) {
            if (notes.isEmpty) {
              return _emptyState(filter, l10n);
            }
            return _NotesView(
              notes: notes,
              selected: _selected,
              viewMode: prefs.viewMode,
              customSort: prefs.sortFor(filter.sceneKey) == NoteSort.custom,
              hasMore: notes.length >= pageSize,
              onLoadMore: () =>
                  ref.read(homePageSizeProvider.notifier).state += 100,
              onOpen: _openNote,
              onLongPress: (NoteSummary note) => _toggleSelection(note.id),
            );
          },
        );

        return CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.keyN, control: true):
                _showCapture,
            const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
                context.push('/search'),
            const SingleActivator(
              LogicalKeyboardKey.comma,
              control: true,
            ): () =>
                context.push('/settings'),
            const SingleActivator(LogicalKeyboardKey.escape): _clearSelection,
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              key: _scaffoldKey,
              drawer: wide
                  ? null
                  : Drawer(
                      width: 308,
                      child: ColoredBox(
                        color: colors.surfaceLow,
                        child: SafeArea(
                          child: _HomeSidebar(
                            onSelect: (HomeFilter value) =>
                                _select(value, closeDrawer: true),
                            onSettings: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/settings');
                            },
                            onAbout: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/settings/about');
                            },
                            onAchievements: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/settings/achievements');
                            },
                            onHelp: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/settings/help');
                            },
                            onCategories: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/categories');
                            },
                            onTags: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/tags');
                            },
                            onReminders: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/reminders');
                            },
                            onCalendar: () {
                              _scaffoldKey.currentState?.closeDrawer();
                              context.push('/calendar');
                            },
                          ),
                        ),
                      ),
                    ),
              appBar: _selectionMode
                  ? _buildSelectionAppBar(l10n, filter, notes, wide)
                  : AppBar(
                      leading: wide
                          ? null
                          : IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).openAppDrawerTooltip,
                              onPressed: () =>
                                  _scaffoldKey.currentState?.openDrawer(),
                              icon: const Icon(Icons.menu_rounded),
                            ),
                      automaticallyImplyLeading: false,
                      title: Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(title, overflow: TextOverflow.ellipsis),
                          ),
                          if (filter.isCategory || filter.isTag)
                            IconButton(
                              tooltip: l10n.homeClearFilter,
                              onPressed: () => _select(
                                const HomeFilter.all(),
                                closeDrawer: false,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                        ],
                      ),
                      actions: <Widget>[
                        if (filter.section == HomeSection.trash &&
                            notes.isNotEmpty)
                          IconButton(
                            tooltip: l10n.homeEmptyTrashAction,
                            onPressed: _confirmEmptyTrash,
                            icon: const Icon(Icons.delete_sweep_outlined),
                          ),
                        IconButton(
                          tooltip: l10n.commonSearch,
                          onPressed: () => context.push('/search'),
                          icon: const Icon(Icons.search_rounded),
                        ),
                        IconButton(
                          tooltip: l10n.homeSort,
                          onPressed: _showSort,
                          icon: const Icon(Icons.sort_rounded),
                        ),
                        IconButton(
                          tooltip: l10n.commonMore,
                          onPressed: _showViewMenu,
                          icon: const Icon(Icons.more_vert_rounded),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                    ),
              floatingActionButton:
                  _selectionMode || filter.section == HomeSection.trash
                  ? null
                  : FloatingActionButton.extended(
                      onPressed: _showCapture,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.homeNewNote),
                    ),
              body: wide
                  ? Row(
                      children: <Widget>[
                        SizedBox(
                          width: AppSpacing.sidebarWidth,
                          child: ColoredBox(
                            color: colors.surfaceLow,
                            child: _HomeSidebar(
                              onSelect: (HomeFilter value) =>
                                  _select(value, closeDrawer: false),
                              onSettings: () => context.push('/settings'),
                              onAbout: () => context.push('/settings/about'),
                              onAchievements: () =>
                                  context.push('/settings/achievements'),
                              onHelp: () => context.push('/settings/help'),
                              onCategories: () => context.push('/categories'),
                              onTags: () => context.push('/tags'),
                              onReminders: () => context.push('/reminders'),
                              onCalendar: () => context.push('/calendar'),
                            ),
                          ),
                        ),
                        VerticalDivider(width: 1, color: colors.outlineVariant),
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              const _DraftBanner(),
                              Expanded(
                                child: RefreshIndicator(
                                  onRefresh: _refresh,
                                  child: content,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: <Widget>[
                        const _DraftBanner(),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _refresh,
                            child: content,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildSelectionAppBar(
    AppLocalizations l10n,
    HomeFilter filter,
    List<NoteSummary> notes,
    bool wide,
  ) {
    final bool trash = filter.section == HomeSection.trash;
    final bool archive = filter.section == HomeSection.archive;
    return AppBar(
      leading: IconButton(
        tooltip: l10n.commonCancel,
        onPressed: _clearSelection,
        icon: const Icon(Icons.close_rounded),
      ),
      title: Text(l10n.homeSelectedCount(_selected.length)),
      actions: <Widget>[
        IconButton(
          tooltip: l10n.commonSelectAll,
          onPressed: () {
            setState(() {
              _selected
                ..clear()
                ..addAll(notes.map((NoteSummary note) => note.id));
            });
          },
          icon: const Icon(Icons.select_all_rounded),
        ),
        if (!trash) ...<Widget>[
          IconButton(
            tooltip: l10n.commonPin,
            onPressed: _batchPin,
            icon: const Icon(Icons.push_pin_rounded),
          ),
          IconButton(
            tooltip: l10n.commonFavorite,
            onPressed: _batchFavorite,
            icon: const Icon(Icons.star_outline_rounded),
          ),
        ],
        PopupMenuButton<String>(
          tooltip: l10n.commonMore,
          onSelected: (String value) {
            switch (value) {
              case 'archive':
                _batchArchive();
              case 'move':
                _batchMove();
              case 'tags':
                _batchTags();
              case 'copy':
                _batchCopy();
              case 'restore':
                _batchRestore();
              case 'delete':
                _batchTrash();
              case 'delete_forever':
                _batchDeleteForever();
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            if (!trash)
              PopupMenuItem<String>(
                value: 'archive',
                child: Text(
                  archive ? l10n.commonUnarchive : l10n.commonArchive,
                ),
              ),
            if (!trash) ...<PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'move',
                child: Text(l10n.noteMoveTo),
              ),
              PopupMenuItem<String>(value: 'tags', child: Text(l10n.noteTags)),
              PopupMenuItem<String>(
                value: 'copy',
                child: Text(l10n.commonCopy),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text(l10n.homeTrash),
              ),
            ],
            if (trash) ...<PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'restore',
                child: Text(l10n.noteRestore),
              ),
              PopupMenuItem<String>(
                value: 'delete_forever',
                child: Text(l10n.noteDeleteForever),
              ),
            ],
          ],
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }

  String _title(HomeFilter filter, AppLocalizations l10n) {
    if (filter.category != null) {
      return filter.category!.name;
    }
    if (filter.tag != null) {
      return '#${filter.tag!.name}';
    }
    return switch (filter.section) {
      HomeSection.all => l10n.homeAllNotes,
      HomeSection.pinned => l10n.homePinned,
      HomeSection.favorites => l10n.homeFavorites,
      HomeSection.archive => l10n.homeArchive,
      HomeSection.trash => l10n.homeTrash,
    };
  }

  Widget _emptyState(HomeFilter filter, AppLocalizations l10n) {
    final ({IconData icon, String title, String body}) copy =
        switch (filter.section) {
          HomeSection.favorites => (
            icon: Icons.star_rounded,
            title: l10n.homeFavoritesEmptyTitle,
            body: l10n.homeFavoritesEmptyBody,
          ),
          HomeSection.pinned => (
            icon: Icons.push_pin_outlined,
            title: l10n.homePinned,
            body: 'Pin a note to keep it at the top of your list.',
          ),
          HomeSection.archive => (
            icon: Icons.inventory_2_outlined,
            title: l10n.homeArchiveEmptyTitle,
            body: l10n.homeArchiveEmptyBody,
          ),
          HomeSection.trash => (
            icon: Icons.delete_outline_rounded,
            title: l10n.homeTrashEmptyTitle,
            body: l10n.homeTrashEmptyBody,
          ),
          HomeSection.all => (
            icon: filter.isTag
                ? Icons.sell_outlined
                : filter.isCategory
                ? Icons.folder_open_rounded
                : Icons.edit_note_rounded,
            title: filter.isTag
                ? l10n.homeTagEmptyTitle
                : filter.isCategory
                ? l10n.homeCategoryEmptyTitle
                : l10n.homeEmptyTitle,
            body: filter.isTag
                ? l10n.homeTagEmptyBody
                : filter.isCategory
                ? l10n.homeCategoryEmptyBody
                : l10n.homeEmptyBody,
          ),
        };

    final bool showAction =
        !filter.isTag &&
        !filter.isCategory &&
        filter.section == HomeSection.all;
    final bool showEmptyTrash = filter.section == HomeSection.trash;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: EmptyState(
            icon: copy.icon,
            title: copy.title,
            message: copy.body,
            action: showAction
                ? FilledButton.icon(
                    onPressed: _showCapture,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.homeEmptyAction),
                  )
                : showEmptyTrash
                ? OutlinedButton.icon(
                    onPressed: _confirmEmptyTrash,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: Text(l10n.homeEmptyTrashAction),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _DraftBanner extends ConsumerWidget {
  const _DraftBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<EditorDraft?> draft = ref.watch(editorDraftProvider);
    return draft.maybeWhen(
      data: (EditorDraft? value) {
        if (value == null) {
          return const SizedBox.shrink();
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: Card(
            color: context.colors.accentTint,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.restore_page_outlined,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.homeDraftTitle,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          value.title.trim().isEmpty
                              ? l10n.homeDraftBody
                              : value.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.colors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(
                      '/editor/new?draft=1&type=${value.noteType.storage}',
                    ),
                    child: Text(l10n.homeDraftResume),
                  ),
                  IconButton(
                    tooltip: l10n.homeDraftDiscard,
                    onPressed: () async {
                      final bootstrap = await ref.read(
                        appBootstrapProvider.future,
                      );
                      await bootstrap.drafts.clear();
                      ref.invalidate(editorDraftProvider);
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _NotesView extends StatelessWidget {
  const _NotesView({
    required this.notes,
    required this.selected,
    required this.viewMode,
    required this.customSort,
    required this.hasMore,
    required this.onLoadMore,
    required this.onOpen,
    required this.onLongPress,
  });

  final List<NoteSummary> notes;
  final Set<int> selected;
  final NoteViewMode viewMode;
  final bool customSort;
  final bool hasMore;
  final VoidCallback onLoadMore;
  final Future<void> Function(NoteSummary note) onOpen;
  final ValueChanged<NoteSummary> onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<NoteSummary> pinned = customSort
        ? const <NoteSummary>[]
        : notes
              .where((NoteSummary note) => note.pinned)
              .toList(growable: false);
    final List<NoteSummary> regular = customSort
        ? notes
        : notes
              .where((NoteSummary note) => !note.pinned)
              .toList(growable: false);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 1120
            ? 3
            : constraints.maxWidth >= 680
            ? 2
            : 1;
        final bool grid = viewMode == NoteViewMode.grid && columns > 1;
        final double padding = constraints.maxWidth >= 900
            ? AppSpacing.xxl
            : AppSpacing.lg;

        final List<Widget> slivers = <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              padding,
              AppSpacing.md,
              padding,
              AppSpacing.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: <Widget>[
                  Text(
                    '${notes.length} ${notes.length == 1 ? 'note' : 'notes'}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  if (viewMode == NoteViewMode.grid && !grid)
                    Icon(
                      Icons.view_list_rounded,
                      size: 16,
                      color: colors.textHint,
                    ),
                ],
              ),
            ),
          ),
        ];

        if (pinned.isNotEmpty) {
          slivers.add(
            SliverToBoxAdapter(
              child: _GroupLabel(label: 'Pinned', padding: padding),
            ),
          );
          slivers.add(_noteSliver(context, pinned, columns, padding, grid));
        }

        if (regular.isNotEmpty) {
          if (pinned.isNotEmpty) {
            slivers.add(
              SliverToBoxAdapter(
                child: _GroupLabel(label: 'Notes', padding: padding),
              ),
            );
          }
          if (customSort || grid) {
            slivers.add(_noteSliver(context, regular, columns, padding, grid));
          } else {
            final Map<String, List<NoteSummary>> groups = _dateGroups(regular);
            for (final MapEntry<String, List<NoteSummary>> entry
                in groups.entries) {
              slivers.add(
                SliverToBoxAdapter(
                  child: _GroupLabel(label: entry.key, padding: padding),
                ),
              );
              slivers.add(
                _noteSliver(context, entry.value, columns, padding, grid),
              );
            }
          }
          slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 96)));
        }

        if (hasMore) {
          slivers.add(
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  AppSpacing.md,
                  padding,
                  0,
                ),
                child: Center(
                  child: OutlinedButton.icon(
                    onPressed: onLoadMore,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: Text(AppLocalizations.of(context).homeLoadMore),
                  ),
                ),
              ),
            ),
          );
        }

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          scrollCacheExtent: const ScrollCacheExtent.pixels(700),
          slivers: slivers,
        );
      },
    );
  }

  Widget _noteSliver(
    BuildContext context,
    List<NoteSummary> notes,
    int columns,
    double padding,
    bool grid,
  ) {
    if (!grid) {
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: padding),
        sliver: SliverList.builder(
          itemCount: notes.length,
          itemBuilder: (BuildContext context, int index) {
            final NoteSummary note = notes[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: NoteCard(
                note: note,
                selected: selected.contains(note.id),
                onTap: () => onOpen(note),
                onLongPress: () => onLongPress(note),
              ),
            );
          },
        ),
      );
    }
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      sliver: SliverGrid.builder(
        itemCount: notes.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisExtent: 226,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
        ),
        itemBuilder: (BuildContext context, int index) {
          final NoteSummary note = notes[index];
          return NoteCard(
            note: note,
            compact: true,
            selected: selected.contains(note.id),
            onTap: () => onOpen(note),
            onLongPress: () => onLongPress(note),
          );
        },
      ),
    );
  }

  static Map<String, List<NoteSummary>> _dateGroups(List<NoteSummary> notes) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final DateTime weekStart = today.subtract(const Duration(days: 7));
    final Map<String, List<NoteSummary>> groups = <String, List<NoteSummary>>{
      'Today': <NoteSummary>[],
      'Yesterday': <NoteSummary>[],
      'This week': <NoteSummary>[],
      'Earlier': <NoteSummary>[],
    };
    for (final NoteSummary note in notes) {
      final DateTime local = note.updatedAt.toLocal();
      final DateTime day = DateTime(local.year, local.month, local.day);
      if (day == today) {
        groups['Today']!.add(note);
      } else if (day == yesterday) {
        groups['Yesterday']!.add(note);
      } else if (day.isAfter(weekStart)) {
        groups['This week']!.add(note);
      } else {
        groups['Earlier']!.add(note);
      }
    }
    groups.removeWhere((String key, List<NoteSummary> value) => value.isEmpty);
    return groups;
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label, required this.padding});

  final String label;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding,
        AppSpacing.lg,
        padding,
        AppSpacing.sm,
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.colors.textTertiary,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _HomeSidebar extends ConsumerWidget {
  const _HomeSidebar({
    required this.onSelect,
    required this.onSettings,
    required this.onAbout,
    required this.onAchievements,
    required this.onHelp,
    required this.onCategories,
    required this.onTags,
    required this.onReminders,
    required this.onCalendar,
  });

  final ValueChanged<HomeFilter> onSelect;
  final VoidCallback onSettings;
  final VoidCallback onAbout;
  final VoidCallback onAchievements;
  final VoidCallback onHelp;
  final VoidCallback onCategories;
  final VoidCallback onTags;
  final VoidCallback onReminders;
  final VoidCallback onCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomeFilter filter = ref.watch(homeFilterProvider);
    final AsyncValue<Map<NoteCollection, int>> countsAsync = ref.watch(
      homeCountsProvider,
    );
    final Map<NoteCollection, int> counts =
        countsAsync.valueOrNull ?? const <NoteCollection, int>{};
    final AsyncValue<List<Category>> categoriesAsync = ref.watch(
      homeCategoriesProvider,
    );
    final AsyncValue<List<Tag>> tagsAsync = ref.watch(homeTagsProvider);
    final Set<int> lockedCategories =
        ref.watch(lockedCategoryIdsProvider).valueOrNull ?? const <int>{};
    final Set<int> unlockedCategories = ref.watch(unlockedCategoryIdsProvider);
    final List<Category> categories =
        (categoriesAsync.valueOrNull ?? const <Category>[])
            .where(
              (Category category) =>
                  !lockedCategories.contains(category.id) ||
                  unlockedCategories.contains(category.id),
            )
            .toList(growable: false);
    final List<Tag> tags = tagsAsync.valueOrNull ?? const <Tag>[];

    final bool isAll =
        filter.section == HomeSection.all &&
        !filter.isCategory &&
        !filter.isTag;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: const BrandLockup(markSize: 38, showTagline: true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: InkWell(
            onTap: onAbout,
            borderRadius: AppRadius.pillAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.accentTint,
                borderRadius: AppRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 14,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.settingsAllFeaturesTitle,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        letterSpacing: 0,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Divider(color: colors.outlineVariant),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            children: <Widget>[
              _NavRow(
                icon: Icons.notes_rounded,
                label: l10n.homeAllNotes,
                trailing: _count(counts[NoteCollection.all]),
                selected: isAll,
                onTap: () => onSelect(const HomeFilter.all()),
              ),
              _NavRow(
                icon: Icons.push_pin_outlined,
                label: l10n.homePinned,
                trailing: _count(counts[NoteCollection.pinned]),
                selected: filter.section == HomeSection.pinned,
                onTap: () => onSelect(const HomeFilter.pinned()),
              ),
              _NavRow(
                icon: Icons.star_outline_rounded,
                label: l10n.homeFavorites,
                trailing: _count(counts[NoteCollection.favorites]),
                selected: filter.section == HomeSection.favorites,
                onTap: () => onSelect(const HomeFilter.favorites()),
              ),
              _NavRow(
                icon: Icons.inventory_2_outlined,
                label: l10n.homeArchive,
                trailing: _count(counts[NoteCollection.archive]),
                selected: filter.section == HomeSection.archive,
                onTap: () => onSelect(const HomeFilter.archive()),
              ),
              _NavRow(
                icon: Icons.delete_outline_rounded,
                label: l10n.homeTrash,
                trailing: _count(counts[NoteCollection.trash]),
                selected: filter.section == HomeSection.trash,
                onTap: () => onSelect(const HomeFilter.trash()),
              ),
              _NavRow(
                icon: Icons.alarm_rounded,
                label: 'Reminders',
                selected: false,
                onTap: onReminders,
              ),
              _NavRow(
                icon: Icons.calendar_month_rounded,
                label: 'Calendar',
                selected: false,
                onTap: onCalendar,
              ),
              _SidebarLabel(
                label: l10n.homeCategories,
                onManage: onCategories,
                manageTooltip: l10n.homeManageCategories,
              ),
              for (final Category category in categories)
                _NavRow(
                  leading: CategoryDot(color: category.color, size: 10),
                  label: category.name,
                  trailing: _count(category.noteCount),
                  selected: filter.category?.id == category.id,
                  onTap: () => onSelect(HomeFilter.category(category)),
                ),
              _SidebarLabel(
                label: l10n.homeTags,
                onManage: onTags,
                manageTooltip: l10n.homeManageTags,
              ),
              for (final Tag tag in tags)
                _NavRow(
                  leading: CategoryDot(color: tag.color, size: 10),
                  label: '#${tag.name}',
                  trailing: _count(tag.noteCount),
                  selected: filter.tag?.id == tag.id,
                  onTap: () => onSelect(HomeFilter.tag(tag)),
                ),
              Divider(color: colors.outlineVariant),
              _NavRow(
                icon: Icons.workspace_premium_outlined,
                label: l10n.achievementsTitle,
                selected: false,
                onTap: onAchievements,
              ),
              _NavRow(
                icon: Icons.help_outline_rounded,
                label: l10n.helpTitle,
                selected: false,
                onTap: onHelp,
              ),
            ],
          ),
        ),
        Divider(color: colors.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: <Widget>[
              _NavRow(
                icon: Icons.tune_rounded,
                label: l10n.homeSettings,
                selected: false,
                onTap: onSettings,
              ),
              _NavRow(
                icon: Icons.info_outline_rounded,
                label: l10n.homeAbout,
                selected: false,
                onTap: onAbout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget? _count(int? value) {
    if (value == null || value == 0) {
      return null;
    }
    return CountBadge(count: value);
  }
}

class _SidebarLabel extends StatelessWidget {
  const _SidebarLabel({
    required this.label,
    required this.onManage,
    required this.manageTooltip,
  });

  final String label;
  final VoidCallback onManage;
  final String manageTooltip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.colors.textTertiary,
                letterSpacing: 1,
              ),
            ),
          ),
          IconButton(
            tooltip: manageTooltip,
            onPressed: onManage,
            icon: const Icon(Icons.settings_rounded, size: 17),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.leading,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Color foreground = selected ? colors.primary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Material(
          color: selected ? colors.accentTintStrong : Colors.transparent,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.mdAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 22,
                      child: Center(
                        child:
                            leading ??
                            Icon(
                              icon ?? Icons.circle_outlined,
                              size: 19,
                              color: foreground,
                            ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: selected ? colors.primary : colors.textPrimary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@immutable
class _SortResult {
  const _SortResult({
    required this.sort,
    required this.ascending,
    this.openReorder = false,
  });

  final NoteSort sort;
  final bool ascending;
  final bool openReorder;
}

class _SortSheet extends StatefulWidget {
  const _SortSheet({required this.selected, required this.ascending});

  final NoteSort selected;
  final bool ascending;

  @override
  State<_SortSheet> createState() => _SortSheetState();
}

class _SortSheetState extends State<_SortSheet> {
  late NoteSort _sort;
  late bool _ascending;

  @override
  void initState() {
    super.initState();
    _sort = widget.selected;
    _ascending = widget.ascending;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              l10n.sortTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<NoteSort>(
            groupValue: _sort,
            onChanged: (NoteSort? value) {
              if (value != null) {
                setState(() => _sort = value);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final NoteSort sort in NoteSort.values)
                  RadioListTile<NoteSort>(
                    value: sort,
                    title: Text(sort.label),
                    subtitle: sort == NoteSort.custom
                        ? Text(l10n.sortCustomHint)
                        : null,
                  ),
              ],
            ),
          ),
          if (_sort == NoteSort.updated ||
              _sort == NoteSort.created ||
              _sort == NoteSort.custom)
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
              ),
              title: Text(
                _ascending ? l10n.sortAscending : l10n.sortDescending,
              ),
              value: _ascending,
              onChanged: (bool value) => setState(() => _ascending = value),
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.commonCancel),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_SortResult(sort: _sort, ascending: _ascending)),
                  child: Text(l10n.commonDone),
                ),
              ),
            ],
          ),
          if (_sort == NoteSort.custom)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).pop(
                  _SortResult(
                    sort: NoteSort.custom,
                    ascending: true,
                    openReorder: true,
                  ),
                ),
                icon: const Icon(Icons.reorder_rounded, size: 18),
                label: Text(l10n.reorderTitle),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.notes});

  final List<NoteSummary> notes;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  late List<NoteSummary> _notes;

  @override
  void initState() {
    super.initState();
    _notes = <NoteSummary>[...widget.notes];
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: Text(
              l10n.reorderTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              l10n.reorderBody,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textTertiary,
              ),
            ),
          ),
          Flexible(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              itemCount: _notes.length,
              onReorderItem: (int oldIndex, int newIndex) {
                setState(() {
                  final NoteSummary note = _notes.removeAt(oldIndex);
                  _notes.insert(newIndex, note);
                });
              },
              itemBuilder: (BuildContext context, int index) {
                final NoteSummary note = _notes[index];
                return ListTile(
                  key: ValueKey<int>(note.id),
                  leading: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle_rounded),
                  ),
                  title: Text(
                    note.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    note.categoryName ?? 'Note',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).pop(_notes.map((NoteSummary note) => note.id).toList()),
                child: Text(l10n.reorderSave),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
