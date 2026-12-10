import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'note_export_service.dart';

final FutureProvider<NoteExportService> noteExportServiceProvider =
    FutureProvider<NoteExportService>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return NoteExportService(bootstrap.notes, bootstrap.paths);
    });
