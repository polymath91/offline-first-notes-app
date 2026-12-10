import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../categories/category_dialogs.dart';
import '../home/home_providers.dart';
import 'import_providers.dart';
import 'import_service.dart';

/// S-50 Import flow: choose a file, preview parsed notes, then create them.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  ImportFormat? _format;
  String? _fileName;
  List<ImportedNote> _notes = const <ImportedNote>[];
  bool _parsing = false;
  bool _importing = false;
  double _progress = 0;
  String? _error;
  CategoryChoice? _category;

  Future<void> _pick(ImportFormat format) async {
    if (_parsing || _importing) {
      return;
    }
    final PlatformFile? picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>[
        format.extension,
        if (format.extension == 'md') 'markdown',
      ],
      dialogTitle: 'Choose a ${format.label}',
    );
    if (picked == null) {
      return;
    }
    String? path = picked.path;
    if (path == null) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final File temp = File(
        '${bootstrap.paths.temp.path}${Platform.pathSeparator}'
        'import_${DateTime.now().millisecondsSinceEpoch}.${format.extension}',
      );
      await temp.writeAsBytes(await picked.readAsBytes(), flush: true);
      path = temp.path;
    }
    setState(() {
      _format = format;
      _fileName = picked.name;
      _notes = const <ImportedNote>[];
      _error = null;
      _parsing = true;
      _progress = 0;
    });
    try {
      final ImportService service = await ref.read(
        importServiceProvider.future,
      );
      final List<ImportedNote> parsed = await service.parseFile(path);
      if (!mounted) {
        return;
      }
      setState(() {
        _notes = parsed;
        _parsing = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = '$error';
          _parsing = false;
        });
      }
    }
  }

  Future<void> _chooseCategory() async {
    final CategoryChoice? choice = await showCategoryPickerDialog(
      context,
      selectedId: _category?.categoryId,
    );
    if (choice == null || !mounted) {
      return;
    }
    setState(() => _category = choice);
  }

  Future<void> _import() async {
    if (_notes.isEmpty || _importing) {
      return;
    }
    setState(() {
      _importing = true;
      _progress = 0;
      _error = null;
    });
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final ImportService service = await ref.read(
        importServiceProvider.future,
      );
      final List<int> ids = await service.createNotes(
        _notes,
        notesDao: bootstrap.notes,
        categoryId: _category?.categoryId,
        onProgress: (int done, int total) {
          if (mounted) {
            setState(() => _progress = done / total);
          }
        },
      );
      ref.invalidate(homeNotesProvider);
      ref.invalidate(homeCategoriesProvider);
      ref.invalidate(homeCountsProvider);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              ids.length == 1
                  ? 'Imported 1 note'
                  : 'Imported ${ids.length} notes',
            ),
          ),
        );
      if (ids.isNotEmpty) {
        context.push('/note/${ids.first}');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
      }
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Import notes')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Text(
                'Bring your writing in',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a format, preview what MyNotes understood, then import. '
                'Nothing leaves this device.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textTertiary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Column(
                  children: <Widget>[
                    for (final ImportFormat format in <ImportFormat>[
                      ImportFormat.docx,
                      ImportFormat.markdown,
                      ImportFormat.text,
                    ]) ...<Widget>[
                      ListTile(
                        leading: Icon(_formatIcon(format)),
                        title: Text(format.label),
                        subtitle: Text(format.subtitle),
                        trailing: _parsing && _format == format
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.folder_open_rounded),
                        onTap: _parsing || _importing
                            ? null
                            : () => _pick(format),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                    ],
                    ListTile(
                      leading: const Icon(Icons.archive_outlined),
                      title: const Text('MyNotes backup (.mynotes)'),
                      subtitle: const Text(
                        'Restore a full library from Backup & restore',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/backup'),
                    ),
                  ],
                ),
              ),
              if (_parsing) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text(
                  'Reading $_fileName…',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ],
              if (_error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _error!,
                  style: TextStyle(color: colors.danger, height: 1.45),
                ),
              ],
              if (_notes.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _notes.length == 1
                            ? '1 note ready'
                            : '${_notes.length} notes ready',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _importing ? null : _chooseCategory,
                      icon: const Icon(Icons.folder_outlined, size: 17),
                      label: Text(
                        _category?.categoryId == null
                            ? 'Add to category'
                            : (_category?.name ?? 'Category'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final ImportedNote note in _notes.take(12))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                note.type == NoteType.checklist
                                    ? Icons.checklist_rounded
                                    : Icons.notes_rounded,
                                size: 18,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  note.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              if (note.attachments.isNotEmpty)
                                Text(
                                  '${note.attachments.length} images',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: colors.textTertiary,
                                        letterSpacing: 0,
                                      ),
                                ),
                            ],
                          ),
                          if (note.preview.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              note.preview,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colors.textSecondary,
                                    height: 1.5,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (_notes.length > 12)
                  Text(
                    'Plus ${_notes.length - 12} more…',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                  ),
                if (_importing) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  LinearProgressIndicator(
                    value: _progress,
                    color: colors.primary,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: _importing ? null : _import,
                  icon: const Icon(Icons.download_done_rounded, size: 18),
                  label: Text(
                    _importing
                        ? 'Importing…'
                        : 'Import ${_notes.length == 1 ? 'note' : '${_notes.length} notes'}',
                  ),
                ),
              ],
              if (_notes.isEmpty && !_parsing && _error == null) ...<Widget>[
                const SizedBox(height: AppSpacing.xxl),
                EmptyState(
                  icon: Icons.upload_file_rounded,
                  title: 'Pick a document to preview',
                  message:
                      'Markdown headings, task lists, DOCX tables, and TXT checkboxes '
                      'are converted into editable notes.',
                  compact: true,
                  action: TextButton(
                    onPressed: () => context.push('/settings/backup'),
                    child: const Text('Restore a MyNotes backup instead'),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              IconTile(
                icon: Icons.tips_and_updates_outlined,
                title: 'Import tips',
                subtitle:
                    'Duplicates are not merged. Imported notes get the “import” source in note info.',
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (BuildContext dialogContext) => AppDialog(
                      title: 'How import maps content',
                      icon: Icons.tips_and_updates_outlined,
                      actions: <Widget>[
                        FilledButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Got it'),
                        ),
                      ],
                      child: const Text(
                        'DOCX: heading styles become headings, numbered paragraphs become '
                        'lists, tables become pipe-separated rows, and embedded media becomes '
                        'image attachments.\n\n'
                        'Markdown: headings, bullet/numbered lists, task checkboxes, blockquotes, '
                        'fenced code, bold/italic/strike, links, and image references are mapped.\n\n'
                        'TXT: UTF-8 and UTF-16 are detected. When every non-empty line is a '
                        '[ ] or [x] item, the note is created as a checklist.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _formatIcon(ImportFormat format) {
    return switch (format) {
      ImportFormat.docx => Icons.description_outlined,
      ImportFormat.markdown => Icons.code_rounded,
      ImportFormat.text => Icons.article_outlined,
      ImportFormat.native => Icons.archive_outlined,
    };
  }
}
