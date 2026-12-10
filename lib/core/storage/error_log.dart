import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Local-only observability (F-131).
///
/// No telemetry leaves the device. Errors are appended to a size-capped log and
/// can be exported by the user from About.
class ErrorLog {
  ErrorLog._();

  static final ErrorLog instance = ErrorLog._();

  static const int _maxBytes = 512 * 1024;

  Directory? _directory;
  final List<String> _pending = <String>[];

  void configure(Directory logsDirectory) {
    _directory = logsDirectory;
    if (!logsDirectory.existsSync()) {
      logsDirectory.createSync(recursive: true);
    }
    final File file = _file;
    if (file.existsSync() && file.lengthSync() > _maxBytes) {
      final File previous = File('${file.path}.1');
      if (previous.existsSync()) {
        previous.deleteSync();
      }
      file.renameSync(previous.path);
    }
    for (final String line in _pending) {
      _append(line);
    }
    _pending.clear();
  }

  File get _file => File('${_directory?.path ?? ''}/app.log');

  void record(Object error, [StackTrace? stackTrace, String? context]) {
    final StringBuffer message = StringBuffer()
      ..write('${DateTime.now().toUtc().toIso8601String()} ')
      ..write(context == null ? '' : '[$context] ')
      ..write('$error');
    if (stackTrace != null) {
      message
        ..write('\n')
        ..write(stackTrace.toString().trimRight());
    }
    log(message.toString());
  }

  void log(String message) {
    if (_directory == null) {
      _pending.add(message);
      if (_pending.length > 100) {
        _pending.removeAt(0);
      }
      debugPrint(message);
      return;
    }
    _append(message);
  }

  void _append(String message) {
    unawaited(_write(message));
  }

  Future<void> _write(String message) async {
    try {
      await _file.writeAsString(
        '$message\n',
        mode: FileMode.append,
        flush: false,
      );
    } on FileSystemException catch (error) {
      debugPrint('ErrorLog write failed: $error');
    }
  }

  Future<String> export({
    String appVersion = '1.0.0',
    int schemaVersion = 0,
  }) async {
    final StringBuffer buffer = StringBuffer()
      ..writeln('MyNotes diagnostics')
      ..writeln('generated: ${DateTime.now().toUtc().toIso8601String()}')
      ..writeln('app version: $appVersion')
      ..writeln('schema version: $schemaVersion')
      ..writeln('platform: ${defaultTargetPlatform.name}')
      ..writeln(
        'os: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      )
      ..writeln('--- log ---');
    final File file = _file;
    if (_directory != null && await file.exists()) {
      final String contents = await file.readAsString();
      final int start = contents.length > 200000 ? contents.length - 200000 : 0;
      buffer.write(contents.substring(start));
    } else if (_pending.isNotEmpty) {
      buffer.writeln(_pending.join('\n'));
    } else {
      buffer.writeln('(no entries)');
    }
    return buffer.toString();
  }
}
