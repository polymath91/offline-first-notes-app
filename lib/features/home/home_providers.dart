import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/security/lock_controller.dart';
import '../../core/settings/editor_draft_repository.dart';
import '../../core/settings/settings_repository.dart';
import '../../core/storage/error_log.dart';

enum HomeSection { all, pinned, favorites, archive, trash }

/// Immutable navigation selection for the home shell.
@immutable
class HomeFilter {
  const HomeFilter._({this.section = HomeSection.all, this.category, this.tag});

  const HomeFilter.all() : this._();
  const HomeFilter.pinned() : this._(section: HomeSection.pinned);
  const HomeFilter.favorites() : this._(section: HomeSection.favorites);
  const HomeFilter.archive() : this._(section: HomeSection.archive);
  const HomeFilter.trash() : this._(section: HomeSection.trash);
  const HomeFilter.category(Category value) : this._(category: value);
  const HomeFilter.tag(Tag value) : this._(tag: value);

  final HomeSection section;
  final Category? category;
  final Tag? tag;

  bool get isCategory => category != null;
  bool get isTag => tag != null;

  NoteCollection get collection {
    if (category != null) {
      return NoteCollection.category;
    }
    if (tag != null) {
      return NoteCollection.tag;
    }
    return switch (section) {
      HomeSection.all => NoteCollection.all,
      HomeSection.pinned => NoteCollection.pinned,
      HomeSection.favorites => NoteCollection.favorites,
      HomeSection.archive => NoteCollection.archive,
      HomeSection.trash => NoteCollection.trash,
    };
  }

  /// Stable key used to persist sort preferences per view.
  String get sceneKey {
    if (category != null) {
      return 'category:${category!.id}';
    }
    if (tag != null) {
      return 'tag:${tag!.id}';
    }
    return section.name;
  }

  NoteQuery query({NoteSort sort = NoteSort.updated, bool ascending = false}) {
    return NoteQuery(
      collection: collection,
      categoryId: category?.id,
      tagId: tag?.id,
      sort: sort,
      ascending: ascending,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HomeFilter &&
        other.section == section &&
        other.category?.id == category?.id &&
        other.tag?.id == tag?.id;
  }

  @override
  int get hashCode => Object.hash(section, category?.id, tag?.id);
}

final StateProvider<HomeFilter> homeFilterProvider = StateProvider<HomeFilter>(
  (Ref ref) => const HomeFilter.all(),
);

/// Number of notes requested by the home list. The "Load more" footer raises
/// this in page-sized steps so 10k-note libraries stay responsive.
final StateProvider<int> homePageSizeProvider = StateProvider<int>(
  (Ref ref) => 100,
);

@immutable
class HomePreferences {
  const HomePreferences({
    this.viewMode = NoteViewMode.list,
    this.sorts = const <String, NoteSort>{},
    this.ascending = const <String, bool>{},
  });

  final NoteViewMode viewMode;
  final Map<String, NoteSort> sorts;
  final Map<String, bool> ascending;

  NoteSort sortFor(String sceneKey) {
    return sorts[sceneKey] ?? NoteSort.updated;
  }

  bool ascendingFor(String sceneKey) {
    return ascending[sceneKey] ?? false;
  }

  HomePreferences copyWith({
    NoteViewMode? viewMode,
    Map<String, NoteSort>? sorts,
    Map<String, bool>? ascending,
  }) {
    return HomePreferences(
      viewMode: viewMode ?? this.viewMode,
      sorts: sorts ?? this.sorts,
      ascending: ascending ?? this.ascending,
    );
  }
}

/// Loads persisted view/sort choices and writes changes back to settings.
class HomePreferencesController extends AsyncNotifier<HomePreferences> {
  static const List<String> _sceneKeys = <String>[
    'all',
    'pinned',
    'favorites',
    'archive',
    'trash',
    'category',
    'tag',
  ];

  @override
  Future<HomePreferences> build() async {
    final SettingsRepository settings = await ref.watch(
      settingsRepositoryProvider.future,
    );
    final Map<String, NoteSort> sorts = <String, NoteSort>{};
    final Map<String, bool> ascending = <String, bool>{};
    for (final String key in _sceneKeys) {
      sorts[key] = await settings.noteSort(key);
      ascending[key] = await settings.noteSortAscending(key);
    }
    return HomePreferences(
      viewMode: await settings.noteViewMode(),
      sorts: sorts,
      ascending: ascending,
    );
  }

  Future<void> setViewMode(NoteViewMode mode) async {
    final HomePreferences current =
        state.valueOrNull ?? const HomePreferences();
    state = AsyncData<HomePreferences>(current.copyWith(viewMode: mode));
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    await settings.setNoteViewMode(mode);
  }

  Future<void> setSort(String sceneKey, NoteSort sort) async {
    final HomePreferences current =
        state.valueOrNull ?? const HomePreferences();
    state = AsyncData<HomePreferences>(
      current.copyWith(
        sorts: <String, NoteSort>{...current.sorts, sceneKey: sort},
      ),
    );
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    await settings.setNoteSort(sceneKey, sort);
  }

  Future<void> setAscending(String sceneKey, bool ascending) async {
    final HomePreferences current =
        state.valueOrNull ?? const HomePreferences();
    state = AsyncData<HomePreferences>(
      current.copyWith(
        ascending: <String, bool>{...current.ascending, sceneKey: ascending},
      ),
    );
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    await settings.setNoteSortAscending(sceneKey, ascending);
  }
}

final homePreferencesProvider =
    AsyncNotifierProvider<HomePreferencesController, HomePreferences>(
      HomePreferencesController.new,
    );

Future<T> _guard<T>(String context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, context);
    rethrow;
  }
}

final homeNotesProvider = FutureProvider.autoDispose<List<NoteSummary>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  final HomeFilter filter = ref.watch(homeFilterProvider);
  final HomePreferences prefs =
      ref.watch(homePreferencesProvider).valueOrNull ?? const HomePreferences();
  final int limit = ref.watch(homePageSizeProvider);
  final List<NoteSummary> notes = await _guard(
    'home_notes',
    () => bootstrap.notes.list(
      filter.query(
        sort: prefs.sortFor(filter.sceneKey),
        ascending: prefs.ascendingFor(filter.sceneKey),
      ),
      limit: limit,
    ),
  );
  final Set<int> lockedCategories =
      ref.watch(lockedCategoryIdsProvider).valueOrNull ?? const <int>{};
  final Set<int> unlockedCategories = ref.watch(unlockedCategoryIdsProvider);
  if (lockedCategories.isEmpty) {
    return notes;
  }
  return notes
      .where(
        (NoteSummary note) =>
            note.categoryId == null ||
            !lockedCategories.contains(note.categoryId) ||
            unlockedCategories.contains(note.categoryId),
      )
      .toList(growable: false);
});

final homeCategoriesProvider = FutureProvider.autoDispose<List<Category>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return _guard('home_categories', bootstrap.categories.list);
});

final homeTagsProvider = FutureProvider.autoDispose<List<Tag>>((Ref ref) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return _guard('home_tags', bootstrap.tags.list);
});

final homeCountsProvider = FutureProvider.autoDispose<Map<NoteCollection, int>>(
  (Ref ref) async {
    final bootstrap = await ref.watch(appBootstrapProvider.future);
    return _guard('home_counts', bootstrap.notes.collectionCounts);
  },
);

final editorDraftProvider = FutureProvider.autoDispose<EditorDraft?>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return _guard('editor_draft', bootstrap.drafts.load);
});
