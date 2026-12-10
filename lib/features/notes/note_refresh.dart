import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/home_providers.dart';
import '../search/search_providers.dart';
import '../widgets/widget_refresh_service.dart';
import 'note_providers.dart';

/// Invalidate every list/search surface after a note mutation.
///
/// Riverpod's auto-dispose family keeps per-note data until the route closes;
/// removing the entry forces the reader/editor to reload the fresh row.
void refreshNoteSurfaces(WidgetRef ref, {int? noteId}) {
  ref.invalidate(homeNotesProvider);
  ref.invalidate(homeCountsProvider);
  ref.invalidate(homeCategoriesProvider);
  ref.invalidate(homeTagsProvider);
  ref.invalidate(searchResultsProvider);
  ref.invalidate(searchHistoryProvider);
  if (noteId != null) {
    ref.invalidate(noteByIdProvider(noteId));
    ref.invalidate(noteChecklistProvider(noteId));
    ref.invalidate(noteVersionsProvider(noteId));
  }
  WidgetRefreshService.instance.requestRefresh();
}

void refreshNoteSurfacesForId(WidgetRef ref, int noteId) {
  refreshNoteSurfaces(ref, noteId: noteId);
}
