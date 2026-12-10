import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:uuid/uuid.dart';

import '../core/database/models.dart';
import '../core/database/note_document_codec.dart';
import '../core/storage/error_log.dart';
import '../features/home/home_providers.dart';
import '../features/search/search_providers.dart';
import 'providers.dart';
import 'router.dart';

/// Receives Android/iOS share payloads and `hashtag://note/<uuid>` deep links.
///
/// Platform plugins are unavailable on some desktop targets; all failures are
/// recorded to the local log and ignored so the app still starts.
Future<void> startIntake(ProviderContainer container) async {
  await Future.wait<void>(<Future<void>>[
    _startLinks(container),
    _startShareIntents(container),
  ]);
}

Future<void> _startLinks(ProviderContainer container) async {
  try {
    final AppLinks links = AppLinks();
    final Uri? initial = await links.getInitialLink();
    if (initial != null) {
      _openLink(initial);
    }
    links.uriLinkStream.listen(
      _openLink,
      onError: (Object error, StackTrace stack) {
        ErrorLog.instance.record(error, stack, 'deep_link_stream');
      },
    );
  } catch (error, stackTrace) {
    // MissingPluginException on unsupported desktop platforms is expected.
    ErrorLog.instance.record(error, stackTrace, 'deep_link_init');
  }
}

Future<void> _startShareIntents(ProviderContainer container) async {
  if (kIsWeb) {
    return;
  }
  final ReceiveSharingIntent intent = ReceiveSharingIntent.instance;
  try {
    final List<SharedMediaFile> initial = await intent.getInitialMedia();
    if (initial.isNotEmpty) {
      await _consumeShare(container, initial);
      await intent.reset();
    }
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, 'share_init');
  }
  try {
    intent.getMediaStream().listen(
      (List<SharedMediaFile> media) {
        unawaited(_consumeShare(container, media));
      },
      onError: (Object error, StackTrace stack) {
        ErrorLog.instance.record(error, stack, 'share_stream');
      },
    );
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, 'share_listen');
  }
}

void _openLink(Uri uri) {
  if (uri.host == 'home') {
    final String capture = uri.queryParameters['capture'] ?? 'text';
    appRouter.go('/home?capture=${Uri.encodeQueryComponent(capture)}');
    return;
  }
  if (uri.host == 'new') {
    final String type = uri.queryParameters['type'] ?? 'text';
    appRouter.go('/editor/new?type=${Uri.encodeQueryComponent(type)}');
    return;
  }
  if (uri.host == 'calendar') {
    final String? date = uri.queryParameters['date'];
    appRouter.go(
      date == null
          ? '/calendar'
          : '/calendar?date=${Uri.encodeQueryComponent(date)}',
    );
    return;
  }
  final String uuid = _noteUuidFromUri(uri);
  if (uuid.isNotEmpty) {
    appRouter.go('/by-uuid/$uuid');
  }
}

String _noteUuidFromUri(Uri uri) {
  if (uri.host == 'note' && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.last;
  }
  if (uri.pathSegments.length >= 2 && uri.pathSegments.first == 'note') {
    return uri.pathSegments.last;
  }
  if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'n') {
    return uri.pathSegments.last;
  }
  return '';
}

String _sharedText(List<SharedMediaFile> media) {
  final StringBuffer buffer = StringBuffer();
  for (final SharedMediaFile file in media) {
    if (file.type == SharedMediaType.text || file.type == SharedMediaType.url) {
      if (buffer.isNotEmpty) {
        buffer.write('\n');
      }
      buffer.write(file.path.trim());
    }
  }
  return buffer.toString().trim();
}

Future<void> _consumeShare(
  ProviderContainer container,
  List<SharedMediaFile> media,
) async {
  if (media.isEmpty) {
    return;
  }
  final String text = _sharedText(media);
  if (text.isNotEmpty) {
    final String? linkedUuid = _extractUuid(text);
    if (linkedUuid != null && media.length == 1) {
      appRouter.go('/by-uuid/$linkedUuid');
      return;
    }
  }

  try {
    final AppBootstrap bootstrap = await container.read(
      appBootstrapProvider.future,
    );
    final List<SharedMediaFile> files = media
        .where(
          (SharedMediaFile file) =>
              file.type == SharedMediaType.image ||
              file.type == SharedMediaType.file ||
              file.type == SharedMediaType.video,
        )
        .toList(growable: false);

    final String title = _titleFor(text: text, files: files);
    final String delta = text.isEmpty
        ? NoteDocumentCodec.empty
        : NoteDocumentCodec.textDelta(text);
    final int noteId = await bootstrap.notes.create(
      NewNote(
        title: title,
        contentDelta: delta,
        plainText: text,
        noteType: NoteType.text,
        createdFrom: 'share',
        platformSource: defaultTargetPlatform.name,
      ),
    );

    if (files.isNotEmpty) {
      final Note? note = await bootstrap.notes.byId(noteId);
      final String noteUuid = note?.uuid ?? const Uuid().v4();
      final Directory target = Directory(
        p.join(bootstrap.paths.attachments.path, noteUuid),
      );
      if (!await target.exists()) {
        await target.create(recursive: true);
      }
      for (final SharedMediaFile file in files) {
        final File source = File(file.path);
        if (!await source.exists()) {
          continue;
        }
        final String name = p.basename(file.path);
        final File destination = File(
          p.join(target.path, '${const Uuid().v4()}_$name'),
        );
        await source.copy(destination.path);
        final String kind = file.type == SharedMediaType.image
            ? 'image'
            : 'file';
        final int size = await destination.length();
        await bootstrap.notes.addAttachment(
          noteId: noteId,
          kind: kind,
          localPath: bootstrap.paths.relativePath(destination.path),
          name: name,
          mimeType: file.mimeType,
          byteSize: size,
        );
      }
    }

    container.invalidate(homeNotesProvider);
    container.invalidate(homeCountsProvider);
    container.invalidate(searchResultsProvider);
    appRouter.go('/note/$noteId/edit');
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, 'share_consume');
  }
}

String? _extractUuid(String value) {
  final Uri? uri = Uri.tryParse(value);
  if (uri == null) {
    return null;
  }
  final String uuid = _noteUuidFromUri(uri);
  return uuid.isEmpty ? null : uuid;
}

String _titleFor({required String text, required List<SharedMediaFile> files}) {
  if (text.isNotEmpty) {
    final String firstLine = text
        .split('\n')
        .firstWhere((String line) => line.trim().isNotEmpty, orElse: () => text)
        .trim();
    if (firstLine.length <= 80) {
      return firstLine;
    }
    return '${firstLine.substring(0, 80).trimRight()}…';
  }
  if (files.isNotEmpty) {
    final String name = p.basenameWithoutExtension(files.first.path);
    return name.trim().isEmpty ? 'Shared note' : name;
  }
  return 'Shared note';
}
