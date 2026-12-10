import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/note_document_codec.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../catalog/catalog_models.dart';
import '../catalog/template_catalog.dart';
import '../data/capture_providers.dart';
import '../data/template_repository.dart';

/// S-21/S-22: browse, preview, and use the 33 built-in templates.
class TemplateGalleryScreen extends ConsumerStatefulWidget {
  const TemplateGalleryScreen({super.key});

  @override
  ConsumerState<TemplateGalleryScreen> createState() =>
      _TemplateGalleryScreenState();
}

class _TemplateGalleryScreenState extends ConsumerState<TemplateGalleryScreen> {
  final TextEditingController _search = TextEditingController();
  String _category = 'All';
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<NoteTemplate>> async = ref.watch(_templatesProvider);
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Templates'),
        actions: <Widget>[
          IconButton(
            tooltip: 'New custom template',
            onPressed: () => _openCustomEditor(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingState(message: 'Opening templates…'),
        error: (Object error, StackTrace stack) => ErrorState(
          message: 'Templates could not be loaded.',
          onRetry: () => ref.invalidate(_templatesProvider),
        ),
        data: (List<NoteTemplate> templates) {
          final List<NoteTemplate> filtered = templates
              .where((NoteTemplate template) {
                final bool category =
                    _category == 'All' ||
                    (_category == 'Custom'
                        ? template.category == 'Custom'
                        : template.category == _category);
                final String needle = _query.trim().toLowerCase();
                final bool search =
                    needle.isEmpty ||
                    template.name.toLowerCase().contains(needle) ||
                    template.plainText.toLowerCase().contains(needle);
                return category && search;
              })
              .toList(growable: false);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      0,
                    ),
                    child: TextField(
                      controller: _search,
                      onChanged: (String value) =>
                          setState(() => _query = value),
                      decoration: const InputDecoration(
                        hintText: 'Search templates',
                        prefixIcon: Icon(Icons.search_rounded),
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
                        for (final String category in <String>[
                          'All',
                          ...TemplateCatalog.categories,
                          'Custom',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: _category == category,
                              onSelected: (_) =>
                                  setState(() => _category = category),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Row(
                      children: <Widget>[
                        Text(
                          '${filtered.length} templates',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: colors.textTertiary),
                        ),
                        const Spacer(),
                        Text(
                          'All free',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: colors.success),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const EmptyState(
                            icon: Icons.article_outlined,
                            title: 'No templates found',
                            message:
                                'Try a different word or create a custom template.',
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: filtered.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 330,
                                  mainAxisExtent: 210,
                                  crossAxisSpacing: AppSpacing.md,
                                  mainAxisSpacing: AppSpacing.md,
                                ),
                            itemBuilder: (BuildContext context, int index) {
                              final NoteTemplate template = filtered[index];
                              return _TemplateCard(
                                template: template,
                                onTap: () => _openPreview(template),
                                onLongPress: template.category == 'Custom'
                                    ? () => _customMenu(template)
                                    : null,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openPreview(NoteTemplate template) async {
    final String? action = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => TemplatePreviewScreen(template: template),
      ),
    );
    if (action == 'use' && mounted) {
      await _useTemplate(template);
    }
  }

  Future<void> _useTemplate(NoteTemplate template) async {
    final repository = await ref.read(templateRepositoryProvider.future);
    final int id = await repository.createNoteFromTemplate(template);
    ref.invalidate(_templatesProvider);
    if (mounted) {
      context.push('/note/$id/edit');
    }
  }

  Future<void> _openCustomEditor({NoteTemplate? template}) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CustomTemplateEditorScreen(template: template),
      ),
    );
    if (saved == true) {
      ref.invalidate(_templatesProvider);
    }
  }

  Future<void> _customMenu(NoteTemplate template) async {
    final String? action = await showAppSheet<String>(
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
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit template'),
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Duplicate'),
                onTap: () => Navigator.of(sheetContext).pop('duplicate'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Delete template'),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) {
      return;
    }
    final repository = await ref.read(templateRepositoryProvider.future);
    switch (action) {
      case 'edit':
        await _openCustomEditor(template: template);
      case 'duplicate':
        await repository.duplicateBuiltin(template);
        ref.invalidate(_templatesProvider);
      case 'delete':
        await repository.deleteCustom(template.key);
        ref.invalidate(_templatesProvider);
    }
  }
}

final FutureProvider<List<NoteTemplate>> _templatesProvider =
    FutureProvider<List<NoteTemplate>>((ref) async {
      final repository = await ref.watch(templateRepositoryProvider.future);
      return repository.allTemplates();
    });

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.onTap,
    this.onLongPress,
  });

  final NoteTemplate template;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final String preview = template.plainText
        .split('\n')
        .where((String line) => line.trim().isNotEmpty)
        .skip(1)
        .take(5)
        .join('\n');
    return Card(
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.accentTint,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Icon(
                      _iconFor(template.category),
                      size: 18,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      template.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (template.category == 'Custom')
                    Icon(
                      Icons.more_horiz_rounded,
                      size: 18,
                      color: colors.textHint,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: Text(
                  preview.isEmpty ? template.plainText : preview,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textTertiary,
                    height: 1.5,
                  ),
                ),
              ),
              Text(
                template.category,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.textHint,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconFor(String category) {
    return switch (category) {
      'Lists' => Icons.checklist_rounded,
      'Plans' => Icons.event_note_rounded,
      'Journals' => Icons.auto_stories_rounded,
      'Ideas' => Icons.lightbulb_outline_rounded,
      _ => Icons.article_outlined,
    };
  }
}

/// S-22: a full-page template preview with a single clear action.
class TemplatePreviewScreen extends ConsumerWidget {
  const TemplatePreviewScreen({super.key, required this.template});

  final NoteTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(template.name)),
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
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: colors.surfaceLowest,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      template.noteTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      template.category,
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      template.plainText,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.65,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop('use'),
                icon: const Icon(Icons.note_add_outlined),
                label: const Text('Use template'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Creates a new note with this structure. Your original templates stay untouched.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S-23: create or edit a custom template from plain text.
class CustomTemplateEditorScreen extends ConsumerStatefulWidget {
  const CustomTemplateEditorScreen({super.key, this.template});

  final NoteTemplate? template;

  @override
  ConsumerState<CustomTemplateEditorScreen> createState() =>
      _CustomTemplateEditorScreenState();
}

class _CustomTemplateEditorScreenState
    extends ConsumerState<CustomTemplateEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.template?.name ?? '');
    _title = TextEditingController(text: widget.template?.noteTitle ?? '');
    _body = TextEditingController(text: widget.template?.plainText ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    final TemplateRepository repository = await ref.read(
      templateRepositoryProvider.future,
    );
    await repository.saveCustom(
      name: _name.text.trim().isEmpty ? 'Custom template' : _name.text.trim(),
      noteTitle: _title.text.trim().isEmpty
          ? _name.text.trim()
          : _title.text.trim(),
      contentDelta: NoteDocumentCodec.textDelta(_body.text),
      plainText: _body.text,
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template == null ? 'New template' : 'Edit template'),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Template name',
                  hintText: 'Morning pages',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Note title',
                  hintText: 'Morning pages',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _body,
                minLines: 10,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Template body',
                  hintText: 'Write the structure you want to reuse.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving…' : 'Save template'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
