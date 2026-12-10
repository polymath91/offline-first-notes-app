import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:io';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/security/lock_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../capture/catalog/catalog_models.dart';
import '../capture/catalog/font_catalog.dart';
import '../capture/catalog/note_background_catalog.dart';
import '../capture/data/background_repository.dart';
import '../capture/data/capture_providers.dart';
import '../capture/widgets/attachment_widgets.dart';
import '../capture/widgets/audio_player_sheet.dart';
import '../capture/widgets/background_widgets.dart';
import '../capture/widgets/local_image_embed.dart';
import 'note_providers.dart';
import 'note_refresh.dart';
import 'note_options_sheet.dart';
import '../locks/lock_flows.dart';

/// S-11 Note reader. Rich text is rendered read-only; checklists can still be
/// toggled inline and write straight back to the canonical Delta.
class NoteReaderScreen extends ConsumerWidget {
  const NoteReaderScreen({super.key, required this.noteId});

  final int noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Note?> noteAsync = ref.watch(noteByIdProvider(noteId));
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.commonBack,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: <Widget>[
          noteAsync.maybeWhen(
            data: (Note? note) => note == null
                ? const SizedBox.shrink()
                : Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: note.favorite
                            ? l10n.commonUnfavorite
                            : l10n.commonFavorite,
                        onPressed: () async {
                          final bootstrap = await ref.read(
                            appBootstrapProvider.future,
                          );
                          await bootstrap.notes.setFavorite(
                            note.id,
                            !note.favorite,
                          );
                          refreshNoteSurfaces(ref, noteId: note.id);
                        },
                        icon: Icon(
                          note.favorite
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: note.favorite ? context.colors.gold : null,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonEdit,
                        onPressed: () => context.push('/note/${note.id}/edit'),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: l10n.noteOptionsTitle,
                        onPressed: () async {
                          await showNoteOptionsSheet(
                            context: context,
                            noteId: note.id,
                            onEdit: () => context.push('/note/${note.id}/edit'),
                          );
                        },
                        icon: const Icon(Icons.more_horiz_rounded),
                      ),
                    ],
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: noteAsync.when(
        loading: () => const LoadingState(message: 'Opening this note…'),
        error: (Object error, StackTrace stack) => ErrorState(
          message: 'This note could not be opened.',
          onRetry: () => ref.invalidate(noteByIdProvider(noteId)),
        ),
        data: (Note? note) {
          if (note == null) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Note not found',
              message: 'It may have been moved to the trash or deleted.',
              action: FilledButton(
                onPressed: () => context.go('/home'),
                child: Text(l10n.homeAllNotes),
              ),
            );
          }
          if (note.locked) {
            final Set<int> unlocked = ref.watch(unlockedNoteIdsProvider);
            if (!unlocked.contains(note.id)) {
              return _LockedNote(
                l10n: l10n,
                onUnlock: () => unlockNoteForSession(context, ref, note.id),
              );
            }
          }
          final int? categoryId = note.categoryId;
          if (categoryId != null) {
            final Set<int> lockedCategories =
                ref.watch(lockedCategoryIdsProvider).valueOrNull ??
                const <int>{};
            final Set<int> unlockedCategories = ref.watch(
              unlockedCategoryIdsProvider,
            );
            if (lockedCategories.contains(categoryId) &&
                !unlockedCategories.contains(categoryId)) {
              return _LockedNote(
                l10n: l10n,
                title: 'Locked category',
                message:
                    'This note belongs to a locked category. Unlock the category to read it.',
                actionLabel: 'Unlock category',
                onUnlock: () =>
                    unlockCategoryForSession(context, ref, categoryId),
              );
            }
          }
          return _ReaderBody(note: note);
        },
      ),
    );
  }
}

class _ReaderBody extends ConsumerWidget {
  const _ReaderBody({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final Widget content = note.type == NoteType.checklist
        ? _ChecklistReader(note: note)
        : _RichReader(note: note);
    final NoteBackground? paper = NoteBackgroundCatalog.byId(note.backgroundId);
    final Color paperText =
        paper != null && paper.startColor.computeLuminance() < 0.42
        ? Colors.white
        : colors.textPrimary;
    final List<CustomBackground> customPapers =
        ref.watch(customBackgroundsProvider).valueOrNull ??
        const <CustomBackground>[];
    CustomBackground? customPaper;
    if (note.customBackgroundId != null) {
      for (final CustomBackground candidate in customPapers) {
        if (candidate.id == note.customBackgroundId) {
          customPaper = candidate;
          break;
        }
      }
    }
    final bootstrap = ref.watch(appBootstrapProvider).valueOrNull;
    final Widget body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          children: <Widget>[
            Text(
              note.displayTitle,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: paperText,
                height: 1.2,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                if (note.categoryName != null) ...<Widget>[
                  CategoryDot(
                    color: note.categoryColor ?? colors.primary,
                    size: 8,
                  ),
                  Text(
                    note.categoryName!,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.textTertiary,
                    ),
                  ),
                ],
                Text(
                  formatFullDate(note.updatedAt),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textHint,
                    letterSpacing: 0,
                  ),
                ),
                Text(
                  l10n.editorWordCount(note.wordCount),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textHint,
                    letterSpacing: 0,
                  ),
                ),
                if (note.archived)
                  Text(
                    '· ${l10n.commonArchive}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textHint,
                      letterSpacing: 0,
                    ),
                  ),
                if (note.isTrashed)
                  Text(
                    '· ${l10n.homeTrash}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.danger,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
            if (note.tags.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final Tag tag in note.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accentTint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '#${tag.name}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Divider(color: colors.outlineVariant),
            const SizedBox(height: AppSpacing.sm),
            content,
            _AttachmentsSection(noteId: note.id),
            if (note.isTrashed) ...<Widget>[
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final bootstrap = await ref.read(
                          appBootstrapProvider.future,
                        );
                        await bootstrap.notes.restore(<int>[note.id]);
                        refreshNoteSurfaces(ref, noteId: note.id);
                      },
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: Text(l10n.noteRestore),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showNoteOptionsSheet(
                        context: context,
                        noteId: note.id,
                      ),
                      icon: const Icon(Icons.delete_forever_rounded, size: 18),
                      label: Text(l10n.noteDeleteForever),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
    if (customPaper != null && bootstrap != null) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.file(
            File(bootstrap.paths.resolve(customPaper.localPath)),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                ColoredBox(color: context.colors.background),
          ),
          ColoredBox(color: customPaper.color),
          if (customPaper.darkVariant)
            const ColoredBox(color: Color(0x55000000)),
          body,
        ],
      );
    }
    if (paper == null) {
      return body;
    }
    return NoteBackgroundCanvas(background: paper, child: body);
  }
}

class _RichReader extends StatefulWidget {
  const _RichReader({required this.note});

  final Note note;

  @override
  State<_RichReader> createState() => _RichReaderState();
}

class _RichReaderState extends State<_RichReader> {
  late final QuillController _controller;

  @override
  void initState() {
    super.initState();
    Document document;
    try {
      document = Document.fromJson(
        NoteDocumentCodec.decodeOps(widget.note.contentDelta),
      );
    } on Object {
      document = Document.fromJson(NoteDocumentCodec.decodeOps(null));
    }
    _controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
      readOnly: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NoteBackground? paper = NoteBackgroundCatalog.byId(
      widget.note.backgroundId,
    );
    final Color textColor =
        paper != null && paper.startColor.computeLuminance() < 0.42
        ? Colors.white
        : context.colors.textPrimary;
    final TextStyle base = NoteFontCatalog.byKey(widget.note.fontKey).styleFor(
      widget.note.fontSize,
      color: textColor,
      height: widget.note.lineHeight,
    );
    DefaultTextBlockStyle block(TextStyle style) => DefaultTextBlockStyle(
      style,
      const HorizontalSpacing(0, 0),
      const VerticalSpacing(4, 0),
      const VerticalSpacing(0, 0),
      null,
    );
    return QuillEditor.basic(
      controller: _controller,
      config: QuillEditorConfig(
        scrollable: false,
        expands: false,
        padding: EdgeInsets.zero,
        checkBoxReadOnly: true,
        enableInteractiveSelection: true,
        customStyles: DefaultStyles(
          paragraph: block(base),
          h1: block(
            base.copyWith(
              fontSize: widget.note.fontSize * 1.9,
              fontWeight: FontWeight.w700,
            ),
          ),
          h2: block(
            base.copyWith(
              fontSize: widget.note.fontSize * 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          h3: block(
            base.copyWith(
              fontSize: widget.note.fontSize * 1.25,
              fontWeight: FontWeight.w600,
            ),
          ),
          bold: base.copyWith(fontWeight: FontWeight.w700),
        ),
        embedBuilders: const <EmbedBuilder>[LocalImageEmbedBuilder()],
      ),
    );
  }
}

class _ChecklistReader extends ConsumerWidget {
  const _ChecklistReader({required this.note});

  final Note note;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    int index,
    bool value,
  ) async {
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.setChecklistItemChecked(note.id, index, value);
      refreshNoteSurfaces(ref, noteId: note.id);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<ChecklistItem>> itemsAsync = ref.watch(
      noteChecklistProvider(note.id),
    );
    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: LinearProgressIndicator(),
      ),
      error: (Object error, StackTrace stack) => Text(
        'Checklist could not be loaded.',
        style: TextStyle(color: context.colors.error),
      ),
      data: (List<ChecklistItem> items) {
        if (items.isEmpty) {
          final List<ChecklistItem> fallback = NoteDocumentCodec.checklistItems(
            note.contentDelta,
            fallbackToLines: true,
          );
          return _ChecklistList(
            note: note,
            items: fallback,
            onToggle: (int index, bool value) =>
                _toggle(context, ref, index, value),
          );
        }
        return _ChecklistList(
          note: note,
          items: items,
          onToggle: (int index, bool value) =>
              _toggle(context, ref, index, value),
        );
      },
    );
  }
}

class _ChecklistList extends StatelessWidget {
  const _ChecklistList({
    required this.note,
    required this.items,
    required this.onToggle,
  });

  final Note note;
  final List<ChecklistItem> items;
  final void Function(int index, bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final NoteBackground? paper = NoteBackgroundCatalog.byId(note.backgroundId);
    final bool darkPaper =
        paper != null && paper.startColor.computeLuminance() < 0.42;
    final Color primary = darkPaper ? Colors.white : colors.textPrimary;
    final Color secondary = darkPaper
        ? const Color(0xCCFFFFFF)
        : colors.textTertiary;
    final int done = items.where((ChecklistItem item) => item.checked).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              AppLocalizations.of(
                context,
              ).editorChecklistProgress(done, items.length),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ),
        for (final (int index, ChecklistItem item) in items.indexed)
          Padding(
            padding: EdgeInsets.only(
              left: item.indent * 20,
              bottom: AppSpacing.xs,
            ),
            child: InkWell(
              onTap: () => onToggle(index, !item.checked),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 36,
                      child: Checkbox(
                        value: item.checked,
                        onChanged: (bool? value) =>
                            onToggle(index, value ?? !item.checked),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          item.text.isEmpty ? ' ' : item.text,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: item.checked ? secondary : primary,
                                decoration: item.checked
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                height: 1.5,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AttachmentsSection extends ConsumerWidget {
  const _AttachmentsSection({required this.noteId});

  final int noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Attachment>> attachments = ref.watch(
      noteAttachmentsProvider(noteId),
    );
    final bootstrap = ref.watch(appBootstrapProvider).valueOrNull;
    return attachments.maybeWhen(
      data: (List<Attachment> values) {
        if (values.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Attachments',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final Attachment attachment in values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: AttachmentTile(
                    attachment: attachment,
                    path: bootstrap == null || attachment.localPath == null
                        ? ''
                        : bootstrap.paths.resolve(attachment.localPath!),
                    onTap: () async {
                      if (bootstrap == null || attachment.localPath == null) {
                        return;
                      }
                      final String path = bootstrap.paths.resolve(
                        attachment.localPath!,
                      );
                      if (attachment.kind == 'audio') {
                        await showAudioPlayerSheet(
                          context,
                          path: path,
                          title: attachment.name ?? 'Voice note',
                        );
                      } else if (attachment.kind == 'image' ||
                          attachment.kind == 'drawing') {
                        await showImagePreview(
                          context,
                          path: path,
                          title: attachment.name ?? 'Attachment',
                        );
                      } else {
                        try {
                          await launchUrl(
                            Uri.file(path),
                            mode: LaunchMode.externalApplication,
                          );
                        } on Object {
                          // No external handler is available.
                        }
                      }
                    },
                  ),
                ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _LockedNote extends StatelessWidget {
  const _LockedNote({
    required this.l10n,
    required this.onUnlock,
    this.title,
    this.message,
    this.actionLabel = 'Unlock note',
  });

  final AppLocalizations l10n;
  final Future<bool> Function() onUnlock;
  final String? title;
  final String? message;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.lock_outline_rounded,
      title: title ?? l10n.editorLockedTitle,
      message: message ?? l10n.editorLockedBody,
      action: FilledButton.icon(
        onPressed: () async {
          await onUnlock();
        },
        icon: const Icon(Icons.lock_open_rounded, size: 18),
        label: Text(actionLabel),
      ),
    );
  }
}
