import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/search_field.dart';
import 'search_providers.dart';

/// S-10 Search: live FTS, history, filters, and match highlighting.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focus;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _focus = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(searchRequestProvider.notifier).state = SearchRequest(
        text: widget.initialQuery,
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) {
        return;
      }
      final SearchRequest current = ref.read(searchRequestProvider);
      ref.read(searchRequestProvider.notifier).state = current.copyWith(
        text: value,
      );
    });
  }

  Future<void> _remember(String query) async {
    if (query.trim().isEmpty) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    if (!await bootstrap.settings.searchHistoryEnabled()) {
      return;
    }
    await bootstrap.searchHistory.add(query);
    if (mounted) {
      ref.invalidate(searchHistoryProvider);
    }
  }

  Future<void> _applyFilters() async {
    final SearchRequest current = ref.read(searchRequestProvider);
    final SearchRequest? next = await showAppSheet<SearchRequest>(
      context: context,
      builder: (BuildContext sheetContext) {
        return _SearchFilterSheet(initial: current);
      },
    );
    if (next != null && mounted) {
      ref.read(searchRequestProvider.notifier).state = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SearchRequest request = ref.watch(searchRequestProvider);
    final bool hasQuery = request.text.trim().isNotEmpty;
    final bool showResults = hasQuery || request.hasFilters;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.commonBack,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          child: SearchField(
            controller: _controller,
            autofocus: true,
            hintText: l10n.searchHint,
            onChanged: _onChanged,
            onSubmitted: (String value) {
              _debounce?.cancel();
              ref.read(searchRequestProvider.notifier).state = request.copyWith(
                text: value,
              );
              _remember(value);
            },
          ),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.searchFilters,
            onPressed: _applyFilters,
            icon: Badge(
              isLabelVisible: request.hasFilters,
              backgroundColor: context.colors.primary,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: <Widget>[
          _ActiveFilterBar(request: request),
          Expanded(
            child: showResults
                ? _ResultsView(
                    request: request,
                    onOpen: (NoteSummary note) {
                      _remember(request.text);
                      context.push('/note/${note.id}');
                    },
                  )
                : _StartView(
                    historyEnabled: ref.watch(searchHistoryEnabledProvider),
                    onQuery: (String value) {
                      _controller.text = value;
                      _controller.selection = TextSelection.collapsed(
                        offset: value.length,
                      );
                      ref.read(searchRequestProvider.notifier).state = request
                          .copyWith(text: value);
                      _remember(value);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterBar extends ConsumerWidget {
  const _ActiveFilterBar({required this.request});

  final SearchRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<String> chips = <String>[
      request.scope != SearchScope.active ? request.scope.label : '',
      if (request.noteType != null) _typeLabel(request.noteType!),
      if (request.categoryId != null) l10n.searchFilterCategory,
      if (request.tagId != null) l10n.searchFilterTag,
      if (request.hasAttachments != null) l10n.searchFilterAttachments,
      if (request.locked != null) l10n.searchFilterLocked,
      if (request.hasColor != null) l10n.searchFilterBackground,
    ].where((String value) => value.isNotEmpty).toList(growable: false);
    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        children: <Widget>[
          for (final String chip in chips)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Chip(
                label: Text(chip),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.close_rounded, size: 15),
            label: Text(l10n.searchClearFilters),
            onPressed: () {
              ref.read(searchRequestProvider.notifier).state = SearchRequest(
                text: request.text,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ResultsView extends ConsumerWidget {
  const _ResultsView({required this.request, required this.onOpen});

  final SearchRequest request;
  final ValueChanged<NoteSummary> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<NoteSummary>> results = ref.watch(
      searchResultsProvider,
    );
    return results.when(
      loading: () => const LoadingState(message: 'Searching…'),
      error: (Object error, StackTrace stack) => ErrorState(
        message: 'Search is unavailable right now.',
        onRetry: () => ref.invalidate(searchResultsProvider),
      ),
      data: (List<NoteSummary> notes) {
        if (notes.isEmpty) {
          return EmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.searchNoResultsTitle,
            message: l10n.searchNoResultsBody,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Text(
                l10n.searchResultsCount(notes.length),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: context.colors.textTertiary,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                itemCount: notes.length,
                separatorBuilder: (_, _) =>
                    Divider(color: context.colors.outlineVariant),
                itemBuilder: (BuildContext context, int index) {
                  final NoteSummary note = notes[index];
                  return _SearchResultTile(
                    note: note,
                    query: request.text,
                    onTap: () => onOpen(note),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    required this.note,
    required this.query,
    required this.onTap,
  });

  final NoteSummary note;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String preview = note.locked
        ? l10n.editorLockedTitle
        : note.plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (note.locked)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Icon(
                      Icons.lock_rounded,
                      size: 14,
                      color: colors.textHint,
                    ),
                  ),
                Expanded(
                  child: _HighlightedText(
                    text: note.displayTitle,
                    query: query,
                    maxLines: 2,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (note.pinned)
                  Icon(Icons.push_pin_rounded, size: 14, color: colors.primary),
              ],
            ),
            if (preview.isNotEmpty) ...<Widget>[
              const SizedBox(height: 3),
              _HighlightedText(
                text: preview,
                query: query,
                maxLines: 2,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                if (note.categoryName != null) ...<Widget>[
                  CategoryDot(
                    color: note.categoryColor ?? colors.primary,
                    size: 7,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    note.categoryName!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textHint,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  formatNoteTimestamp(note.updatedAt),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textHint,
                    letterSpacing: 0,
                  ),
                ),
                if (note.tags.isNotEmpty) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      note.tags.map((String tag) => '#$tag').join(' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.text,
    required this.query,
    required this.style,
    this.maxLines,
  });

  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final List<String> tokens = query
        .trim()
        .split(RegExp(r'\s+'))
        .where((String token) => token.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) {
      return Text(
        text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    final RegExp pattern = RegExp(
      '(${tokens.map(RegExp.escape).join('|')})',
      caseSensitive: false,
    );
    final List<TextSpan> spans = <TextSpan>[];
    int start = 0;
    for (final RegExpMatch match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: TextStyle(
            backgroundColor: context.colors.highlight,
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _StartView extends ConsumerWidget {
  const _StartView({required this.historyEnabled, required this.onQuery});

  final AsyncValue<bool> historyEnabled;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool enabled = historyEnabled.valueOrNull ?? true;
    final List<String> history = enabled
        ? (ref.watch(searchHistoryProvider).valueOrNull ?? const <String>[])
        : const <String>[];
    if (history.isEmpty) {
      return EmptyState(
        icon: Icons.manage_search_rounded,
        title: l10n.searchStartTitle,
        message: l10n.searchStartBody,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.searchRecent,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final bootstrap = await ref.read(appBootstrapProvider.future);
                await bootstrap.searchHistory.clear();
                ref.invalidate(searchHistoryProvider);
              },
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: Text(l10n.searchClearHistory),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final String query in history)
              ActionChip(
                avatar: const Icon(Icons.history_rounded, size: 16),
                label: Text(query),
                onPressed: () => onQuery(query),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxxl),
        Text(
          l10n.searchStartBody,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.colors.textTertiary,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _SearchFilterSheet extends ConsumerStatefulWidget {
  const _SearchFilterSheet({required this.initial});

  final SearchRequest initial;

  @override
  ConsumerState<_SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends ConsumerState<_SearchFilterSheet> {
  late SearchScope _scope;
  NoteType? _type;
  int? _categoryId;
  int? _tagId;
  bool? _attachments;
  bool? _locked;
  bool? _color;

  @override
  void initState() {
    super.initState();
    _scope = widget.initial.scope;
    _type = widget.initial.noteType;
    _categoryId = widget.initial.categoryId;
    _tagId = widget.initial.tagId;
    _attachments = widget.initial.hasAttachments;
    _locked = widget.initial.locked;
    _color = widget.initial.hasColor;
  }

  SearchRequest get _result {
    return widget.initial.copyWith(
      scope: _scope,
      noteType: _type,
      categoryId: _categoryId,
      tagId: _tagId,
      hasAttachments: _attachments,
      locked: _locked,
      hasColor: _color,
      clearNoteType: _type == null,
      clearCategory: _categoryId == null,
      clearTag: _tagId == null,
      clearAttachments: _attachments == null,
      clearLocked: _locked == null,
      clearColor: _color == null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Category> categories =
        ref.watch(searchCategoriesProvider).valueOrNull ?? const <Category>[];
    final List<Tag> tags =
        ref.watch(searchTagsProvider).valueOrNull ?? const <Tag>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.searchFilters,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          _Label(text: l10n.searchFilterScope),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              for (final SearchScope scope in SearchScope.values)
                ChoiceChip(
                  label: Text(scope.label),
                  selected: _scope == scope,
                  onSelected: (_) => setState(() => _scope = scope),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Label(text: l10n.searchFilterType),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              ChoiceChip(
                label: Text(l10n.commonAll),
                selected: _type == null,
                onSelected: (_) => setState(() => _type = null),
              ),
              for (final NoteType type in <NoteType>[
                NoteType.text,
                NoteType.rich,
                NoteType.checklist,
              ])
                ChoiceChip(
                  label: Text(_typeLabel(type)),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                ),
            ],
          ),
          if (categories.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            _Label(text: l10n.searchFilterCategory),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                ChoiceChip(
                  label: Text(l10n.commonAll),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final Category category in categories)
                  ChoiceChip(
                    avatar: CategoryDot(color: category.color, size: 8),
                    label: Text(category.name),
                    selected: _categoryId == category.id,
                    onSelected: (_) =>
                        setState(() => _categoryId = category.id),
                  ),
              ],
            ),
          ],
          if (tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            _Label(text: l10n.searchFilterTag),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                ChoiceChip(
                  label: Text(l10n.commonAll),
                  selected: _tagId == null,
                  onSelected: (_) => setState(() => _tagId = null),
                ),
                for (final Tag tag in tags)
                  ChoiceChip(
                    avatar: CategoryDot(color: tag.color, size: 8),
                    label: Text('#${tag.name}'),
                    selected: _tagId == tag.id,
                    onSelected: (_) => setState(() => _tagId = tag.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.searchFilterAttachments),
            value: _attachments ?? false,
            onChanged: (bool value) =>
                setState(() => _attachments = value ? true : null),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.searchFilterLocked),
            value: _locked ?? false,
            onChanged: (bool value) =>
                setState(() => _locked = value ? true : null),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.searchFilterBackground),
            value: _color ?? false,
            onChanged: (bool value) =>
                setState(() => _color = value ? true : null),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _scope = SearchScope.active;
                      _type = null;
                      _categoryId = null;
                      _tagId = null;
                      _attachments = null;
                      _locked = null;
                      _color = null;
                    });
                  },
                  child: Text(l10n.searchClearFilters),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_result),
                  child: Text(l10n.commonDone),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _typeLabel(NoteType type) {
    return switch (type) {
      NoteType.text => 'Text',
      NoteType.rich => 'Rich text',
      NoteType.checklist => 'Checklist',
      NoteType.drawing => 'Drawing',
    };
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: context.colors.textSecondary),
      ),
    );
  }
}

String _typeLabel(NoteType type) {
  return switch (type) {
    NoteType.text => 'Text',
    NoteType.rich => 'Rich text',
    NoteType.checklist => 'Checklist',
    NoteType.drawing => 'Drawing',
  };
}
