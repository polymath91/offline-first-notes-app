import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// A connected cloud account. Access tokens stay in platform secure storage or
/// inside the sign-in plugin; this table stores only display metadata.
@immutable
class SyncAccount {
  const SyncAccount({
    required this.id,
    required this.provider,
    required this.email,
    required this.displayName,
    required this.status,
    this.lastSyncAt,
  });

  factory SyncAccount.fromRow(Map<String, Object?> row) {
    final int? last = (row['last_sync_at'] as num?)?.toInt();
    return SyncAccount(
      id: row['id'] as int,
      provider: row['provider'] as String? ?? 'google_drive',
      email: row['account_email'] as String? ?? '',
      displayName: row['display_name'] as String? ?? '',
      status: row['status'] as String? ?? 'idle',
      lastSyncAt: last == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(last, isUtc: true),
    );
  }

  final int id;
  final String provider;
  final String email;
  final String displayName;
  final String status;
  final DateTime? lastSyncAt;
}

/// Read/write access to the sync metadata tables from §6.3.
class SyncRepository {
  SyncRepository(this._db);

  final Database _db;

  static const String provider = 'google_drive';

  Future<SyncAccount?> account() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'sync_accounts',
      where: 'provider = ?',
      whereArgs: <Object?>[provider],
      orderBy: 'id ASC',
      limit: 1,
    );
    return rows.isEmpty ? null : SyncAccount.fromRow(rows.first);
  }

  Future<void> saveAccount({
    required String email,
    required String displayName,
    String status = 'connected',
  }) async {
    final SyncAccount? existing = await account();
    if (existing == null) {
      await _db.insert('sync_accounts', <String, Object?>{
        'provider': provider,
        'account_email': email,
        'display_name': displayName,
        'last_sync_at': null,
        'status': status,
      });
    } else {
      await _db.update(
        'sync_accounts',
        <String, Object?>{
          'account_email': email,
          'display_name': displayName,
          'status': status,
          if (existing.email != email) 'last_sync_at': null,
        },
        where: 'id = ?',
        whereArgs: <Object?>[existing.id],
      );
    }
  }

  Future<void> updateLastSync({String status = 'idle'}) async {
    await _db.update(
      'sync_accounts',
      <String, Object?>{
        'last_sync_at': DateTime.now().toUtc().millisecondsSinceEpoch,
        'status': status,
      },
      where: 'provider = ?',
      whereArgs: <Object?>[provider],
    );
  }

  Future<void> setStatus(String status) async {
    await _db.update(
      'sync_accounts',
      <String, Object?>{'status': status},
      where: 'provider = ?',
      whereArgs: <Object?>[provider],
    );
  }

  Future<void> clear() async {
    await _db.delete(
      'sync_accounts',
      where: 'provider = ?',
      whereArgs: <Object?>[provider],
    );
    await _db.delete('sync_state');
    await _db.delete('sync_queue');
    await _db.delete('sync_conflicts');
  }

  /// Number of notes changed since the last successful upload.
  Future<int> pendingChangeCount() async {
    final SyncAccount? current = await account();
    final int? last = current?.lastSyncAt?.millisecondsSinceEpoch;
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      last == null
          ? 'SELECT COUNT(*) AS count FROM notes'
          : 'SELECT COUNT(*) AS count FROM notes WHERE updated_at > ?',
      last == null ? const <Object?>[] : <Object?>[last],
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required String op,
    String? payloadJson,
  }) async {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.insert('sync_queue', <String, Object?>{
      'entity_type': entityType,
      'entity_id': entityId,
      'op': op,
      'payload_json': payloadJson,
      'attempt_count': 0,
      'next_attempt_at': now,
      'created_at': now,
    });
  }

  Future<int> pendingQueueCount() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT COUNT(*) AS count FROM sync_queue',
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> clearQueue() => _db.delete('sync_queue');

  Future<void> recordState({
    required String entityType,
    required String entityId,
    required int localRevision,
    String? remoteId,
    String? remoteEtag,
    String? deviceId,
  }) async {
    await _db.insert('sync_state', <String, Object?>{
      'entity_type': entityType,
      'entity_id': entityId,
      'local_revision': localRevision,
      'remote_id': remoteId,
      'remote_etag': remoteEtag,
      'last_synced_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      'device_id': deviceId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
