import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/security/lock_controller.dart';
import '../../core/storage/error_log.dart';

/// Live search request. The search screen debounces text before updating this
/// provider so the DAO is not queried on every keystroke (F-042).
final StateProvider<SearchRequest> searchRequestProvider =
    StateProvider<SearchRequest>((Ref ref) => const SearchRequest());

final searchResultsProvider = FutureProvider.autoDispose<List<NoteSummary>>((
  Ref ref,
) async {
  final SearchRequest request = ref.watch(searchRequestProvider);
  if (request.text.trim().isEmpty && !request.hasFilters) {
    return const <NoteSummary>[];
  }
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  try {
    final List<NoteSummary> results = await bootstrap.notes.search(request);
    final Set<int> lockedCategories =
        ref.watch(lockedCategoryIdsProvider).valueOrNull ?? const <int>{};
    final Set<int> unlockedCategories = ref.watch(unlockedCategoryIdsProvider);
    if (lockedCategories.isEmpty) {
      return results;
    }
    return results
        .where(
          (NoteSummary note) =>
              note.categoryId == null ||
              !lockedCategories.contains(note.categoryId) ||
              unlockedCategories.contains(note.categoryId),
        )
        .toList(growable: false);
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, 'search');
    rethrow;
  }
});

final searchHistoryProvider = FutureProvider.autoDispose<List<String>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return bootstrap.searchHistory.recent();
});

final searchHistoryEnabledProvider = FutureProvider.autoDispose<bool>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return bootstrap.settings.searchHistoryEnabled();
});

/// Category and tag option lists for the search filter sheet.
final searchCategoriesProvider = FutureProvider.autoDispose<List<Category>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return bootstrap.categories.list();
});

final searchTagsProvider = FutureProvider.autoDispose<List<Tag>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return bootstrap.tags.list();
});
