import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

@immutable
class GoogleDriveAccount {
  const GoogleDriveAccount({required this.email, required this.displayName});

  final String email;
  final String displayName;
}

@immutable
class DriveBackup {
  const DriveBackup({
    required this.id,
    required this.name,
    required this.modifiedAt,
    this.bytes = 0,
  });

  factory DriveBackup.fromDrive(drive.File file) {
    return DriveBackup(
      id: file.id ?? '',
      name: file.name ?? 'MyNotes backup',
      modifiedAt:
          file.modifiedTime?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      bytes: int.tryParse(file.size ?? '') ?? 0,
    );
  }

  final String id;
  final String name;
  final DateTime modifiedAt;
  final int bytes;

  String get formattedSize {
    if (bytes <= 0) {
      return 'Size unavailable';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Google Drive v3 client scoped to the hidden `appDataFolder`.
///
/// OAuth configuration is supplied at build time with
/// `--dart-define=GOOGLE_SIGN_IN_CLIENT_ID=...` (iOS/desktop) and
/// `GOOGLE_SERVER_CLIENT_ID` (Android) or `google-services.json`.
class GoogleDriveService {
  GoogleDriveService({GoogleSignIn? signIn})
    : _signIn =
          signIn ??
          GoogleSignIn(
            scopes: <String>[
              drive.DriveApi.driveAppdataScope,
              'email',
              'profile',
            ],
            clientId: _env('GOOGLE_SIGN_IN_CLIENT_ID'),
            serverClientId: _env('GOOGLE_SERVER_CLIENT_ID'),
          );

  final GoogleSignIn _signIn;
  http.Client? _httpClient;
  drive.DriveApi? _drive;

  static String? _env(String key) {
    final String value = _readDefine(key);
    return value.isEmpty ? null : value;
  }

  static String _readDefine(String key) {
    // `String.fromEnvironment` requires a literal key, so list the supported
    // keys explicitly while keeping one place for configuration.
    return switch (key) {
      'GOOGLE_SIGN_IN_CLIENT_ID' => const String.fromEnvironment(
        'GOOGLE_SIGN_IN_CLIENT_ID',
      ),
      'GOOGLE_SERVER_CLIENT_ID' => const String.fromEnvironment(
        'GOOGLE_SERVER_CLIENT_ID',
      ),
      _ => '',
    };
  }

  Future<GoogleDriveAccount?> currentAccount() async {
    try {
      final GoogleSignInAccount? account = await _signIn.signInSilently(
        suppressErrors: true,
      );
      if (account == null) {
        return null;
      }
      _bind(account);
      return GoogleDriveAccount(
        email: account.email,
        displayName: account.displayName ?? account.email,
      );
    } on Object {
      return null;
    }
  }

  Future<GoogleDriveAccount?> signIn() async {
    final GoogleSignInAccount? account = await _signIn.signIn();
    if (account == null) {
      return null;
    }
    _bind(account);
    return GoogleDriveAccount(
      email: account.email,
      displayName: account.displayName ?? account.email,
    );
  }

  Future<void> signOut() async {
    try {
      await _signIn.signOut();
      await _signIn.disconnect();
    } on Object {
      // Signing out is best-effort; local data remains untouched.
    }
    _httpClient?.close();
    _httpClient = null;
    _drive = null;
  }

  void _bind(GoogleSignInAccount account) {
    _httpClient?.close();
    _httpClient = _GoogleAuthClient(account);
    _drive = drive.DriveApi(_httpClient!);
  }

  Future<drive.DriveApi> _api() async {
    final drive.DriveApi? existing = _drive;
    if (existing != null) {
      return existing;
    }
    final GoogleDriveAccount? account = await currentAccount();
    if (account == null) {
      throw StateError('Sign in to Google Drive first.');
    }
    return _drive!;
  }

  Future<List<DriveBackup>> listBackups({int limit = 30}) async {
    final drive.DriveApi api = await _api();
    final drive.FileList list = await api.files.list(
      spaces: 'appDataFolder',
      q: "trashed = false and name contains '.mynotes'",
      orderBy: 'modifiedTime desc',
      pageSize: limit,
      $fields: 'files(id,name,modifiedTime,size)',
    );
    return (list.files ?? const <drive.File>[])
        .map(DriveBackup.fromDrive)
        .toList(growable: false);
  }

  Future<DriveBackup> uploadBackup(File file, {String? name}) async {
    final drive.DriveApi api = await _api();
    final String fileName =
        name ??
        'mynotes_${DateTime.now().toUtc().millisecondsSinceEpoch}.mynotes';
    final drive.Media media = drive.Media(
      file.openRead(),
      await file.length(),
      contentType: 'application/zip',
    );
    final drive.File metadata = drive.File()
      ..name = fileName
      ..parents = <String>['appDataFolder'];
    final drive.File created = await api.files.create(
      metadata,
      uploadMedia: media,
      $fields: 'id,name,modifiedTime,size',
    );
    await _prune(api);
    return DriveBackup.fromDrive(created);
  }

  Future<File> downloadBackup(DriveBackup backup, String path) async {
    final drive.DriveApi api = await _api();
    final Object result = await api.files.get(
      backup.id,
      downloadOptions: drive.DownloadOptions.fullMedia,
    );
    if (result is! drive.Media) {
      throw StateError('Google Drive did not return the backup contents.');
    }
    final File target = File(path);
    await target.parent.create(recursive: true);
    final IOSink sink = target.openWrite();
    try {
      await for (final List<int> chunk in result.stream) {
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return target;
  }

  Future<void> deleteBackup(DriveBackup backup) async {
    final drive.DriveApi api = await _api();
    await api.files.delete(backup.id);
  }

  Future<void> _prune(drive.DriveApi api, {int keep = 5}) async {
    try {
      final List<DriveBackup> backups = await listBackups(limit: keep + 10);
      for (final DriveBackup backup in backups.skip(keep)) {
        await api.files.delete(backup.id);
      }
    } on Object {
      // Pruning is optional; the newest upload already succeeded.
    }
  }
}

/// Adds GoogleSignIn's bearer header to every Drive request. `authHeaders`
/// refreshes the token through the sign-in plugin when needed.
class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._account);

  final GoogleSignInAccount _account;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final Map<String, String> headers = await _account.authHeaders;
    request.headers.addAll(headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
