import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/search_field.dart';
import 'support_actions.dart';

/// S-58 Report issue: category, description, screenshots, notes, diagnostics.
class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key, this.initialCategory});

  final String? initialCategory;

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  static const List<String> _categories = <String>[
    'bug',
    'sync',
    'data',
    'reminders',
    'feature',
    'other',
  ];

  final TextEditingController _description = TextEditingController();
  final List<XFile> _screenshots = <XFile>[];
  final ImagePicker _picker = ImagePicker();
  late String _category;
  List<NoteSummary> _notes = <NoteSummary>[];
  bool _includeDiagnostics = true;
  bool _includeContent = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _category = _categories.contains(widget.initialCategory)
        ? widget.initialCategory!
        : 'bug';
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  String _categoryLabel(AppLocalizations l10n, String value) {
    return switch (value) {
      'sync' => l10n.reportCategorySync,
      'data' => l10n.reportCategoryData,
      'reminders' => l10n.reportCategoryReminders,
      'feature' => l10n.reportCategoryFeature,
      'other' => l10n.reportCategoryOther,
      _ => l10n.reportCategoryBug,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              Text(
                l10n.reportSubtitle,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.reportCategory,
                  prefixIcon: const Icon(Icons.sell_outlined, size: 20),
                ),
                items: <DropdownMenuItem<String>>[
                  for (final String value in _categories)
                    DropdownMenuItem<String>(
                      value: value,
                      child: Text(_categoryLabel(l10n, value)),
                    ),
                ],
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _description,
                minLines: 5,
                maxLines: 10,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.reportDescription,
                  hintText: l10n.reportDescriptionHint,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SectionCard(
                icon: Icons.sticky_note_2_outlined,
                title: l10n.reportAttachNotes,
                body: l10n.reportAttachNotesBody,
                trailing: TextButton(
                  onPressed: _notes.isEmpty
                      ? null
                      : () => setState(() => _notes = <NoteSummary>[]),
                  child: Text(l10n.reportClearNotes),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_notes.isEmpty)
                      Text(
                        l10n.reportNoNotesSelected,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: colors.textHint),
                      )
                    else
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          for (final NoteSummary note in _notes)
                            InputChip(
                              avatar: Icon(
                                note.locked
                                    ? Icons.lock_outline_rounded
                                    : Icons.description_outlined,
                                size: 16,
                              ),
                              label: Text(
                                note.displayTitle,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onDeleted: () => setState(
                                () => _notes.removeWhere(
                                  (NoteSummary item) => item.id == note.id,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: _pickNotes,
                      icon: const Icon(Icons.playlist_add_rounded, size: 18),
                      label: Text(l10n.reportAttachNotes),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SectionCard(
                icon: Icons.image_outlined,
                title: l10n.reportAttachScreenshots,
                body: l10n.reportAttachScreenshotsBody,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_screenshots.isNotEmpty) ...<Widget>[
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          for (int i = 0; i < _screenshots.length; i++)
                            _ScreenshotThumb(
                              file: _screenshots[i],
                              onRemove: () =>
                                  setState(() => _screenshots.removeAt(i)),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    OutlinedButton.icon(
                      onPressed: _pickScreenshots,
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 18,
                      ),
                      label: Text(l10n.reportAddScreenshot),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      value: _includeDiagnostics,
                      onChanged: (bool value) =>
                          setState(() => _includeDiagnostics = value),
                      secondary: Icon(
                        Icons.monitor_heart_outlined,
                        color: colors.primary,
                      ),
                      title: Text(l10n.reportIncludeDiagnostics),
                      subtitle: Text(l10n.reportIncludeDiagnosticsBody),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    SwitchListTile(
                      value: _includeContent,
                      onChanged: (bool value) =>
                          setState(() => _includeContent = value),
                      secondary: Icon(
                        Icons.text_snippet_outlined,
                        color: colors.warning,
                      ),
                      title: Text(l10n.reportIncludeContent),
                      subtitle: Text(l10n.reportIncludeContentBody),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.visibility_outlined,
                      color: colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.reportPrivacyTitle,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: colors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.reportPrivacyBody,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.textSecondary,
                                  height: 1.45,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(l10n.reportSend),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _busy ? null : _copy,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(l10n.reportCopy),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: _busy ? null : _email,
                icon: const Icon(Icons.mail_outline_rounded, size: 18),
                label: Text(l10n.reportEmail),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickNotes() async {
    final List<NoteSummary>? result = await context.push<List<NoteSummary>>(
      '/settings/help/report/notes',
      extra: List<NoteSummary>.unmodifiable(_notes),
    );
    if (result != null && mounted) {
      setState(() => _notes = result);
    }
  }

  Future<void> _pickScreenshots() async {
    try {
      final List<XFile> files = await _picker.pickMultiImage(
        imageQuality: 82,
        maxWidth: 2000,
      );
      if (files.isNotEmpty && mounted) {
        setState(() => _screenshots.addAll(files));
      }
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'report_screenshot');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<String> _composeReport() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StringBuffer buffer = StringBuffer()
      ..writeln('${l10n.appTitle} · ${l10n.reportTitle}')
      ..writeln('${l10n.reportCategory}: ${_categoryLabel(l10n, _category)}')
      ..writeln('app: ${AppInfo.versionLabel}')
      ..writeln(
        'platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      )
      ..writeln('locale: ${Localizations.localeOf(context).toLanguageTag()}')
      ..writeln('')
      ..writeln('${l10n.reportDescription}:')
      ..writeln(_description.text.trim())
      ..writeln('');

    if (_notes.isNotEmpty) {
      buffer.writeln('${l10n.reportSelectedNotes}:');
      for (final NoteSummary note in _notes) {
        buffer.writeln(
          '- ${note.displayTitle} '
          '(${DateFormat.yMMMd().format(note.updatedAt.toLocal())})',
        );
        if (_includeContent && !note.locked) {
          final String excerpt = note.plainText
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (excerpt.isNotEmpty) {
            buffer.writeln(
              '  ${excerpt.length > 400 ? '${excerpt.substring(0, 400)}…' : excerpt}',
            );
          }
        }
      }
      buffer.writeln('');
    }

    if (_includeDiagnostics) {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final int schemaVersion = await bootstrap.database.schemaVersion();
      buffer
        ..writeln('--- diagnostics ---')
        ..writeln(
          await ErrorLog.instance.export(
            appVersion: AppInfo.version,
            schemaVersion: schemaVersion,
          ),
        );
    } else {
      buffer.writeln('(diagnostics not included)');
    }
    return buffer.toString();
  }

  bool _validate(AppLocalizations l10n) {
    if (_description.text.trim().length < 5) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportDescriptionRequired)));
      return false;
    }
    return true;
  }

  Future<void> _share() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_validate(l10n)) {
      return;
    }
    setState(() => _busy = true);
    try {
      final String report = await _composeReport();
      await SharePlus.instance.share(
        ShareParams(
          text: report,
          subject: '${l10n.appTitle} · ${l10n.reportTitle}',
          files: _screenshots.isEmpty ? null : <XFile>[..._screenshots],
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.reportReady)));
      }
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'report_share');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _copy() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_validate(l10n)) {
      return;
    }
    setState(() => _busy = true);
    try {
      await Clipboard.setData(ClipboardData(text: await _composeReport()));
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.reportCopied)));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _email() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_validate(l10n)) {
      return;
    }
    setState(() => _busy = true);
    try {
      final bool sent = await sendSupportEmail(
        subject: '${l10n.appTitle} · ${l10n.reportTitle}',
        body: await _composeReport(),
      );
      if (!sent && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.supportEmailMissing)));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }
}

/// S-59 Report note picker with a privacy warning and a five-note cap.
class ReportNotePickerScreen extends ConsumerStatefulWidget {
  const ReportNotePickerScreen({
    super.key,
    this.initialSelection = const <NoteSummary>[],
  });

  final List<NoteSummary> initialSelection;

  @override
  ConsumerState<ReportNotePickerScreen> createState() =>
      _ReportNotePickerScreenState();
}

class _ReportNotePickerScreenState
    extends ConsumerState<ReportNotePickerScreen> {
  final TextEditingController _controller = TextEditingController();
  late final Future<List<NoteSummary>> _future;
  late final Map<int, NoteSummary> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = <int, NoteSummary>{
      for (final NoteSummary note in widget.initialSelection) note.id: note,
    };
    _future = ref
        .read(appBootstrapProvider.future)
        .then(
          (bootstrap) => bootstrap.notes.list(const NoteQuery(), limit: 500),
        );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final String query = _query.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportNotesTitle),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              _selected.clear();
              setState(() {});
            },
            child: Text(l10n.reportClearNotes),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.reportNotesSubtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SearchField(
                      controller: _controller,
                      hintText: l10n.reportNotesSearchHint,
                      onChanged: (String value) =>
                          setState(() => _query = value),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 15,
                          color: colors.textHint,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            l10n.reportNotesPrivacy,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.textHint, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<NoteSummary>>(
                  future: _future,
                  builder:
                      (
                        BuildContext context,
                        AsyncSnapshot<List<NoteSummary>> snapshot,
                      ) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const LoadingState();
                        }
                        if (snapshot.hasError) {
                          return EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: l10n.reportNotesEmpty,
                            message: '${snapshot.error}',
                            compact: true,
                          );
                        }
                        final List<NoteSummary>
                        notes = (snapshot.data ?? const <NoteSummary>[])
                            .where(
                              (NoteSummary note) =>
                                  query.isEmpty ||
                                  note.title.toLowerCase().contains(query) ||
                                  note.plainText.toLowerCase().contains(query),
                            )
                            .toList(growable: false);
                        if (notes.isEmpty) {
                          return EmptyState(
                            icon: Icons.search_off_rounded,
                            title: l10n.reportNotesEmpty,
                            message: l10n.helpNoResultsBody,
                            compact: true,
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm,
                            0,
                            AppSpacing.sm,
                            AppSpacing.xxl,
                          ),
                          itemCount: notes.length,
                          separatorBuilder: (BuildContext context, int index) =>
                              Divider(height: 1, color: colors.outlineVariant),
                          itemBuilder: (BuildContext context, int index) {
                            final NoteSummary note = notes[index];
                            final bool checked = _selected.containsKey(note.id);
                            return CheckboxListTile(
                              value: checked,
                              onChanged: (_) => _toggle(note, l10n),
                              secondary: Icon(
                                note.locked
                                    ? Icons.lock_outline_rounded
                                    : note.type == NoteType.checklist
                                    ? Icons.checklist_rounded
                                    : Icons.description_outlined,
                                color: checked
                                    ? colors.primary
                                    : colors.textTertiary,
                                size: 20,
                              ),
                              title: Text(
                                note.displayTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                note.categoryName ?? note.type.storage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          },
                        );
                      },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.pop<List<NoteSummary>>(
                        _selected.values.toList(growable: false),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        '${l10n.reportNotesDone} (${_selected.length})',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggle(NoteSummary note, AppLocalizations l10n) {
    if (_selected.containsKey(note.id)) {
      setState(() => _selected.remove(note.id));
      return;
    }
    if (_selected.length >= 5) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportNotesLimit)));
      return;
    }
    setState(() => _selected[note.id] = note);
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 20, color: colors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 2),
            Text(
              body,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textTertiary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _ScreenshotThumb extends StatelessWidget {
  const _ScreenshotThumb({required this.file, required this.onRemove});

  final XFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        ClipRRect(
          borderRadius: AppRadius.mdAll,
          child: Image.file(
            File(file.path),
            width: 82,
            height: 82,
            fit: BoxFit.cover,
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stackTrace) {
                  return Container(
                    width: 82,
                    height: 82,
                    color: colors.surfaceContainer,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: colors.textHint,
                    ),
                  );
                },
          ),
        ),
        Positioned(
          top: -8,
          right: -8,
          child: Material(
            color: colors.inverseSurface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: colors.inverseOnSurface,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
