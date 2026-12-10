import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/storage/error_log.dart';

Future<T> _guard<T>(String context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, context);
    rethrow;
  }
}

final noteByIdProvider = FutureProvider.autoDispose.family<Note?, int>((
  Ref ref,
  int id,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return _guard('note_by_id', () => bootstrap.notes.byId(id));
});

final noteByUuidProvider = FutureProvider.autoDispose.family<Note?, String>((
  Ref ref,
  String uuid,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return _guard('note_by_uuid', () => bootstrap.notes.byUuid(uuid));
});

final noteChecklistProvider = FutureProvider.autoDispose
    .family<List<ChecklistItem>, int>((Ref ref, int noteId) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard(
        'note_checklist',
        () => bootstrap.notes.checklistItems(noteId),
      );
    });

final noteVersionsProvider = FutureProvider.autoDispose
    .family<List<NoteVersion>, int>((Ref ref, int noteId) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard('note_versions', () => bootstrap.notes.versions(noteId));
    });

final noteAttachmentsProvider = FutureProvider.autoDispose
    .family<List<Attachment>, int>((Ref ref, int noteId) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard(
        'note_attachments',
        () => bootstrap.notes.attachmentsForNote(noteId),
      );
    });

/// Notes shown in the manual reorder sheet for the current collection.
final sortableNotesProvider = FutureProvider.autoDispose
    .family<List<NoteSummary>, String>((Ref ref, String sceneKey) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard(
        'sortable_notes',
        () => bootstrap.notes.list(
          const NoteQuery(sort: NoteSort.custom, ascending: true),
          limit: 500,
        ),
      );
    });
