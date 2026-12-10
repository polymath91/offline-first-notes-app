import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/storage/error_log.dart';
import 'widget_models.dart';
import 'widget_repository.dart';

Future<T> _guard<T>(String context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, context);
    rethrow;
  }
}

final widgetRepositoryProvider = FutureProvider<WidgetRepository>((
  Ref ref,
) async {
  return (await ref.watch(appBootstrapProvider.future)).widgets;
});

final widgetListProvider = FutureProvider.autoDispose<List<AppWidget>>((
  Ref ref,
) async {
  final WidgetRepository repository = await ref.watch(
    widgetRepositoryProvider.future,
  );
  return _guard('widget_list', repository.list);
});

final widgetByIdProvider = FutureProvider.autoDispose.family<AppWidget?, int>((
  Ref ref,
  int id,
) async {
  final WidgetRepository repository = await ref.watch(
    widgetRepositoryProvider.future,
  );
  return _guard('widget_by_id', () => repository.byId(id));
});

final widgetPreviewProvider = FutureProvider.autoDispose
    .family<WidgetPreviewData, WidgetDraft>((Ref ref, WidgetDraft draft) async {
      final WidgetRepository repository = await ref.watch(
        widgetRepositoryProvider.future,
      );
      return _guard('widget_preview', () => repository.preview(draft));
    });

final widgetNoteSearchProvider = FutureProvider.autoDispose
    .family<List<NoteSummary>, String>((Ref ref, String query) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard('widget_note_search', () async {
        final String text = query.trim();
        if (text.isEmpty) {
          return bootstrap.notes.list(const NoteQuery(), limit: 80);
        }
        return bootstrap.notes.search(
          SearchRequest(text: text, scope: SearchScope.active, limit: 80),
        );
      });
    });

final widgetCategoryChoicesProvider =
    FutureProvider.autoDispose<List<Category>>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard('widget_category_choices', bootstrap.categories.list);
    });
