import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers.dart';
import '../../../core/database/models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../data/attachment_repository.dart';
import '../data/capture_providers.dart';
import '../widgets/attachment_widgets.dart';
import '../widgets/audio_player_sheet.dart';

/// S-28: attachment manager with type filters, totals, open, and cleanup.
class FileManagerScreen extends ConsumerStatefulWidget {
  const FileManagerScreen({super.key});

  @override
  ConsumerState<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends ConsumerState<FileManagerScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<List<AttachmentWithNote>> async = ref.watch(
      attachmentLibraryProvider,
    );
    final AsyncValue<StorageSummary> summaryAsync = ref.watch(
      storageSummaryProvider,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attachments'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Clean up orphan files',
            onPressed: _cleanup,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: summaryAsync.when(
                  loading: () =>
                      const SizedBox(height: 86, child: LoadingState()),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (StorageSummary summary) => Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.accentTint,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: colors.surfaceLowest,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Icon(
                                Icons.folder_copy_outlined,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    summary.formatted,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${summary.count} attachments stored privately in app storage',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: colors.textTertiary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (summary.byKind.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: <Widget>[
                              for (final MapEntry<String, int> kind
                                  in summary.byKind.entries)
                                Chip(
                                  label: Text(
                                    '${kind.key} ${_bytes(kind.value)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    for (final ({String id, String label}) filter
                        in <({String id, String label})>[
                          (id: 'all', label: 'All'),
                          (id: 'image', label: 'Images'),
                          (id: 'drawing', label: 'Drawings'),
                          (id: 'audio', label: 'Audio'),
                          (id: 'file', label: 'Files'),
                        ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(filter.label),
                          selected: _filter == filter.id,
                          onSelected: (_) =>
                              setState(() => _filter = filter.id),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: async.when(
                  loading: () =>
                      const LoadingState(message: 'Reading attachments…'),
                  error: (Object error, StackTrace stack) => ErrorState(
                    message: 'Attachments could not be loaded.',
                    onRetry: () => ref.invalidate(attachmentLibraryProvider),
                  ),
                  data: (List<AttachmentWithNote> rows) {
                    final List<AttachmentWithNote> filtered = _filter == 'all'
                        ? rows
                        : rows
                              .where(
                                (AttachmentWithNote row) =>
                                    row.attachment.kind == _filter,
                              )
                              .toList(growable: false);
                    if (filtered.isEmpty) {
                      return const EmptyState(
                        icon: Icons.attach_file_rounded,
                        title: 'Nothing here yet',
                        message:
                            'Photos, voice notes, drawings, and files attached to notes appear here.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final AttachmentWithNote row = filtered[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: _AttachmentRow(
                              row: row,
                              onOpen: () => _open(row),
                              onDelete: () => _delete(row),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> _resolve(Attachment attachment) async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    return attachment.localPath == null
        ? ''
        : bootstrap.paths.resolve(attachment.localPath!);
  }

  Future<void> _open(AttachmentWithNote row) async {
    final String path = await _resolve(row.attachment);
    if (!mounted) {
      return;
    }
    if (row.attachment.kind == 'audio') {
      await showAudioPlayerSheet(
        context,
        path: path,
        title: row.attachment.name ?? row.noteTitle,
      );
      return;
    }
    if (row.attachment.kind == 'image' || row.attachment.kind == 'drawing') {
      await showImagePreview(
        context,
        path: path,
        title: row.attachment.name ?? row.noteTitle,
      );
      return;
    }
    try {
      final bool opened = await launchUrl(
        Uri.file(path),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        _message('No app is available to open this file.');
      }
    } on Object {
      if (mounted) {
        _message('This file could not be opened.');
      }
    }
  }

  Future<void> _delete(AttachmentWithNote row) async {
    final bool? confirmed = await showAppSheet<bool>(
      context: context,
      builder: (BuildContext sheetContext) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Remove attachment?',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'The file will be deleted from app storage. The note stays in place.',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: const Text('Keep'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: sheetContext.colors.danger,
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: const Text('Remove'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    await repository.remove(row.attachment.id);
    ref.invalidate(attachmentLibraryProvider);
    ref.invalidate(storageSummaryProvider);
  }

  Future<void> _cleanup() async {
    final AttachmentRepository repository = await ref.read(
      attachmentRepositoryProvider.future,
    );
    final int removed = await repository.cleanupOrphans();
    ref.invalidate(attachmentLibraryProvider);
    ref.invalidate(storageSummaryProvider);
    _message(
      removed == 0
          ? 'Everything is already tidy.'
          : 'Removed $removed orphaned files.',
    );
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static String _bytes(int value) {
    if (value < 1024) {
      return '${value}B';
    }
    if (value < 1024 * 1024) {
      return '${(value / 1024).toStringAsFixed(0)}K';
    }
    return '${(value / (1024 * 1024)).toStringAsFixed(1)}M';
  }
}

class _AttachmentRow extends ConsumerWidget {
  const _AttachmentRow({
    required this.row,
    required this.onOpen,
    required this.onDelete,
  });

  final AttachmentWithNote row;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<dynamic> bootstrap = ref.watch(appBootstrapProvider);
    final String path = bootstrap.maybeWhen(
      data: (dynamic value) => row.attachment.localPath == null
          ? ''
          : value.paths.resolve(row.attachment.localPath!),
      orElse: () => '',
    );
    return AttachmentTile(
      attachment: row.attachment,
      path: path,
      onTap: onOpen,
      onDelete: onDelete,
    );
  }
}
