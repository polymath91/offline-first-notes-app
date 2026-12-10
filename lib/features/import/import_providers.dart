import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../capture/data/capture_providers.dart';
import 'import_service.dart';

final FutureProvider<ImportService> importServiceProvider =
    FutureProvider<ImportService>((Ref ref) async {
      final attachments = await ref.watch(attachmentRepositoryProvider.future);
      return ImportService(attachments);
    });
