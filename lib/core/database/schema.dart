import 'package:sqflite/sqflite.dart';

import 'seed_data.dart';

/// SQLite schema for MyNotes.
///
/// Every table from CLONE_PLAN.md §6.3 is created up front so later phases can
/// add features without destructive migration. Phase 1 only reads/writes
/// [app_meta], `notes`, `categories`, `tags`, `note_tags`, `settings`, and
/// `recent_items`.
abstract final class Schema {
  static const int version = 3;

  static Future<void> create(Database db) async {
    for (final String statement in _tables) {
      await db.execute(statement);
    }
    for (final String statement in _indexes) {
      await db.execute(statement);
    }

    final bool ftsEnabled = await _createFts(db);
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.insert('app_meta', <String, Object?>{
      'key': 'schema_version',
      'value': '$version',
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('app_meta', <String, Object?>{
      'key': 'fts5_enabled',
      'value': ftsEnabled ? 'true' : 'false',
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await SeedData.seed(db);
  }

  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Numbered migrations are applied in order. Version 1 is the initial
    // schema, created by [create]; future versions add their own step here.
    for (int target = oldVersion + 1; target <= newVersion; target++) {
      final Future<void> Function(DatabaseExecutor db)? step =
          _migrations[target];
      if (step != null) {
        await step(db);
      }
    }
  }

  /// Ordered migrations for versions after the initial create.
  static final Map<int, Future<void> Function(DatabaseExecutor db)>
  _migrations = <int, Future<void> Function(DatabaseExecutor db)>{
    2: (DatabaseExecutor db) async {
      final List<Map<String, Object?>> columns = await db.rawQuery(
        'PRAGMA table_info(tags)',
      );
      final bool hasSortOrder = columns.any(
        (Map<String, Object?> column) => column['name'] == 'sort_order',
      );
      if (!hasSortOrder) {
        await db.execute(
          'ALTER TABLE tags ADD COLUMN sort_order REAL NOT NULL DEFAULT 0',
        );
      }
    },
    3: (DatabaseExecutor db) async {
      // Early builds used a contentless FTS table. FTS5 cannot delete those
      // rows without replaying the exact old content, which made renamed tags
      // remain searchable. Rebuild as a content-storing table so updates and
      // deletes are exact.
      final List<Map<String, Object?>> notesTable = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'notes'",
      );
      if (notesTable.isEmpty) {
        return;
      }
      for (final String trigger in <String>[
        'notes_fts_ai',
        'notes_fts_ad',
        'notes_fts_au',
      ]) {
        await db.execute('DROP TRIGGER IF EXISTS $trigger');
      }
      await db.execute('DROP TABLE IF EXISTS notes_fts');
      final bool fts = await _createFts(db);
      if (fts) {
        await _rebuildFts(db);
      } else {
        await _rebuildPlainFts(db);
      }
    },
  };

  static bool _ftsAvailable = false;

  static bool get ftsCreated => _ftsAvailable;

  static Future<bool> _createFts(DatabaseExecutor db) async {
    try {
      await db.execute(_ftsTable);
      for (final String trigger in _ftsTriggers) {
        await db.execute(trigger);
      }
      _ftsAvailable = true;
      return true;
    } on DatabaseException {
      // Older Android SQLite builds may not ship FTS5. Fall back to a plain
      // shadow table so search still works; the DAO switches query strategy.
      _ftsAvailable = false;
      try {
        await db.execute(_plainFtsTable);
        for (final String trigger in _plainFtsTriggers) {
          await db.execute(trigger);
        }
      } on DatabaseException {
        // Search is optional in Phase 1; app_meta records the failure.
      }
      return false;
    }
  }

  /// Rebuilds every search row from the canonical note, tag, and category
  /// tables. Used by the FTS migration and available for diagnostics.
  /// Rebuilds every search row from the canonical note, tag, and category
  /// tables. Used by the FTS migration and available after backup restore.
  static Future<void> rebuildSearchIndex(DatabaseExecutor db) async {
    final List<Map<String, Object?>> fts = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'notes_fts'",
    );
    if (fts.isNotEmpty) {
      await db.execute('DELETE FROM notes_fts');
      await _rebuildFts(db);
      return;
    }
    final List<Map<String, Object?>> plain = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'notes_fts_plain'",
    );
    if (plain.isNotEmpty) {
      await db.execute('DELETE FROM notes_fts_plain');
      await _rebuildPlainFts(db);
    }
  }

  static Future<void> _rebuildFts(DatabaseExecutor db) async {
    final List<Map<String, Object?>> rows = await db.rawQuery('''
SELECT n.id, n.title, n.plain_text, n.locked, c.name AS category_name,
  (
    SELECT GROUP_CONCAT(t.name, ' ')
    FROM tags t
    JOIN note_tags nt ON nt.tag_id = t.id
    WHERE nt.note_id = n.id
  ) AS tag_names
FROM notes n
LEFT JOIN categories c ON c.id = n.category_id
''');
    for (final Map<String, Object?> row in rows) {
      final bool locked = (row['locked'] as num?)?.toInt() == 1;
      await db.rawInsert(
        'INSERT INTO notes_fts(rowid, title, body, tags, category) '
        'VALUES(?, ?, ?, ?, ?)',
        <Object?>[
          row['id'],
          row['title'] as String? ?? '',
          locked ? '' : (row['plain_text'] as String? ?? ''),
          row['tag_names'] as String? ?? '',
          row['category_name'] as String? ?? '',
        ],
      );
    }
  }

  /// Rebuilds the plain fallback table on SQLite builds without FTS5.
  static Future<void> _rebuildPlainFts(DatabaseExecutor db) async {
    final List<Map<String, Object?>> rows = await db.rawQuery('''
SELECT n.id, n.title, n.plain_text, n.locked, c.name AS category_name,
  (
    SELECT GROUP_CONCAT(t.name, ' ')
    FROM tags t
    JOIN note_tags nt ON nt.tag_id = t.id
    WHERE nt.note_id = n.id
  ) AS tag_names
FROM notes n
LEFT JOIN categories c ON c.id = n.category_id
''');
    for (final Map<String, Object?> row in rows) {
      final bool locked = (row['locked'] as num?)?.toInt() == 1;
      await db.insert('notes_fts_plain', <String, Object?>{
        'rowid': row['id'],
        'title': row['title'] as String? ?? '',
        'body': locked ? '' : (row['plain_text'] as String? ?? ''),
        'tags': row['tag_names'] as String? ?? '',
        'category': row['category_name'] as String? ?? '',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// Detects which search table is available on an already-open database.
  static Future<bool> detectFts(Database db) async {
    final List<Map<String, Object?>> rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'notes_fts'",
    );
    _ftsAvailable = rows.isNotEmpty;
    return _ftsAvailable;
  }

  static const String _ftsTable = '''
CREATE VIRTUAL TABLE IF NOT EXISTS notes_fts USING fts5(
  title,
  body,
  tags,
  category,
  tokenize='unicode61 remove_diacritics 2'
)
''';

  static const String _plainFtsTable = '''
CREATE TABLE IF NOT EXISTS notes_fts_plain (
  rowid INTEGER PRIMARY KEY,
  title TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL DEFAULT '',
  tags TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT ''
)
''';

  static const List<String> _ftsTriggers = <String>[
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_ai AFTER INSERT ON notes BEGIN
  INSERT INTO notes_fts(rowid, title, body, tags, category)
  VALUES (
    new.id,
    new.title,
    CASE WHEN new.locked = 1 THEN '' ELSE new.plain_text END,
    '',
    ''
  );
END
''',
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_ad AFTER DELETE ON notes BEGIN
  DELETE FROM notes_fts WHERE rowid = old.id;
END
''',
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_au AFTER UPDATE OF title, plain_text, locked ON notes BEGIN
  DELETE FROM notes_fts WHERE rowid = old.id;
  INSERT INTO notes_fts(rowid, title, body, tags, category)
  VALUES (
    new.id,
    new.title,
    CASE WHEN new.locked = 1 THEN '' ELSE new.plain_text END,
    '',
    ''
  );
END
''',
  ];

  static const List<String> _plainFtsTriggers = <String>[
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_plain_ai AFTER INSERT ON notes BEGIN
  INSERT OR REPLACE INTO notes_fts_plain(rowid, title, body, tags, category)
  VALUES (
    new.id,
    new.title,
    CASE WHEN new.locked = 1 THEN '' ELSE new.plain_text END,
    '',
    ''
  );
END
''',
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_plain_ad AFTER DELETE ON notes BEGIN
  DELETE FROM notes_fts_plain WHERE rowid = old.id;
END
''',
    '''
CREATE TRIGGER IF NOT EXISTS notes_fts_plain_au AFTER UPDATE OF title, plain_text, locked ON notes BEGIN
  INSERT OR REPLACE INTO notes_fts_plain(rowid, title, body, tags, category)
  VALUES (
    new.id,
    new.title,
    CASE WHEN new.locked = 1 THEN '' ELSE new.plain_text END,
    '',
    ''
  );
END
''',
  ];

  static const List<String> _tables = <String>[
    '''
CREATE TABLE IF NOT EXISTS app_meta (
  key TEXT PRIMARY KEY,
  value TEXT,
  updated_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS locks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  scope TEXT NOT NULL CHECK (scope IN ('app', 'note', 'category')),
  target_id INTEGER,
  method TEXT NOT NULL CHECK (method IN ('pin', 'pattern', 'password', 'biometric')),
  secret_hash TEXT,
  salt TEXT,
  iterations INTEGER,
  recovery_email TEXT,
  security_question TEXT,
  security_answer_hash TEXT,
  failed_attempts INTEGER NOT NULL DEFAULT 0,
  locked_until INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL COLLATE NOCASE,
  description TEXT,
  color TEXT NOT NULL,
  icon TEXT,
  sort_order REAL NOT NULL,
  lock_id INTEGER REFERENCES locks(id) ON DELETE SET NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS notebooks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES notebooks(id) ON DELETE SET NULL,
  sort_order REAL NOT NULL DEFAULT 0,
  locked INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS custom_backgrounds (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  uri TEXT,
  local_path TEXT,
  color TEXT,
  pinned INTEGER NOT NULL DEFAULT 0,
  dark_variant INTEGER NOT NULL DEFAULT 0,
  status INTEGER NOT NULL DEFAULT 0
)
''',
    '''
CREATE TABLE IF NOT EXISTS notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  title_delta TEXT,
  content_delta TEXT NOT NULL,
  content_html TEXT,
  content_version INTEGER NOT NULL DEFAULT 1,
  plain_text TEXT NOT NULL DEFAULT '',
  note_type TEXT NOT NULL CHECK (note_type IN ('text', 'rich', 'checklist', 'drawing')),
  category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
  notebook_id INTEGER REFERENCES notebooks(id) ON DELETE SET NULL,
  pinned INTEGER NOT NULL DEFAULT 0,
  pin_time INTEGER,
  favorite INTEGER NOT NULL DEFAULT 0,
  archived INTEGER NOT NULL DEFAULT 0,
  archived_at INTEGER,
  deleted_at INTEGER,
  locked INTEGER NOT NULL DEFAULT 0,
  lock_id INTEGER REFERENCES locks(id) ON DELETE SET NULL,
  background_id INTEGER,
  custom_background_id INTEGER REFERENCES custom_backgrounds(id) ON DELETE SET NULL,
  sticky_color TEXT,
  sticky_type INTEGER NOT NULL DEFAULT 0,
  font_key TEXT,
  font_size REAL NOT NULL DEFAULT 16,
  line_height REAL NOT NULL DEFAULT 1.4,
  text_align INTEGER NOT NULL DEFAULT 0,
  image_size INTEGER NOT NULL DEFAULT 0,
  word_count INTEGER NOT NULL DEFAULT 0,
  has_checklist INTEGER NOT NULL DEFAULT 0,
  has_attachments INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  user_modified_at INTEGER,
  system_modified_at INTEGER,
  created_from TEXT,
  platform_source TEXT,
  app_version TEXT,
  user_id TEXT,
  collaborators TEXT,
  location_lat REAL,
  location_lng REAL,
  location_name TEXT,
  sort_order REAL,
  source_meta TEXT
)
''',
    '''
CREATE TABLE IF NOT EXISTS tags (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL COLLATE NOCASE,
  color TEXT NOT NULL,
  sort_order REAL NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS note_tags (
  note_id INTEGER NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (note_id, tag_id)
)
''',
    '''
CREATE TABLE IF NOT EXISTS drawings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  note_id INTEGER REFERENCES notes(id) ON DELETE CASCADE,
  version INTEGER NOT NULL DEFAULT 1,
  orientation INTEGER NOT NULL DEFAULT 0,
  background_id INTEGER,
  background_path TEXT,
  elements_json TEXT,
  images_json TEXT,
  width INTEGER,
  height INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  note_id INTEGER REFERENCES notes(id) ON DELETE CASCADE,
  draw_id INTEGER REFERENCES drawings(id) ON DELETE SET NULL,
  kind TEXT NOT NULL CHECK (kind IN ('image', 'audio', 'file', 'drawing', 'pdf')),
  uri TEXT,
  local_path TEXT,
  name TEXT,
  mime_type TEXT,
  byte_size INTEGER,
  duration_ms INTEGER,
  width INTEGER,
  height INTEGER,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  deleted_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS note_resources (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  note_id INTEGER,
  resource_type INTEGER,
  is_draw INTEGER NOT NULL DEFAULT 0,
  resource_file_url TEXT,
  name TEXT,
  width INTEGER,
  height INTEGER,
  length INTEGER,
  size INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS note_versions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  note_id INTEGER NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  title TEXT,
  content_delta TEXT,
  plain_text TEXT,
  created_at INTEGER NOT NULL,
  reason TEXT,
  device_id TEXT
)
''',
    '''
CREATE TABLE IF NOT EXISTS reminders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  note_id INTEGER REFERENCES notes(id) ON DELETE CASCADE,
  trigger_at INTEGER NOT NULL,
  timezone TEXT,
  repeat_rule TEXT,
  ringtone_uri TEXT,
  snooze_minutes INTEGER,
  last_fired_at INTEGER,
  enabled INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS note_templates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT UNIQUE NOT NULL,
  template_name TEXT,
  note_title TEXT,
  content_delta TEXT,
  plain_text TEXT,
  note_type TEXT,
  style_json TEXT,
  is_custom INTEGER NOT NULL DEFAULT 0,
  builtin_key TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS res_config (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  version INTEGER,
  type TEXT,
  data TEXT,
  updated_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS note_order (
  scene_key TEXT PRIMARY KEY,
  scene_id TEXT,
  note_id_list TEXT,
  updated_at INTEGER,
  status INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value_json TEXT,
  value_type INTEGER NOT NULL DEFAULT 0,
  flag INTEGER NOT NULL DEFAULT 1,
  updated_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS app_widgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  platform_widget_id TEXT,
  family TEXT NOT NULL,
  style_id TEXT,
  note_id INTEGER,
  category_id INTEGER,
  config_json TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE IF NOT EXISTS widget_styles (
  id TEXT PRIMARY KEY,
  family TEXT NOT NULL,
  name TEXT,
  config_json TEXT,
  is_custom INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL DEFAULT 0
)
''',
    '''
CREATE TABLE IF NOT EXISTS backups (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  kind TEXT,
  path TEXT,
  byte_size INTEGER,
  note_count INTEGER,
  attachment_count INTEGER,
  created_at INTEGER,
  status TEXT,
  error TEXT
)
''',
    '''
CREATE TABLE IF NOT EXISTS sync_accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  provider TEXT,
  account_email TEXT,
  display_name TEXT,
  last_sync_at INTEGER,
  status TEXT
)
''',
    '''
CREATE TABLE IF NOT EXISTS sync_state (
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  local_revision INTEGER,
  remote_id TEXT,
  remote_etag TEXT,
  last_synced_at INTEGER,
  device_id TEXT,
  PRIMARY KEY (entity_type, entity_id)
)
''',
    '''
CREATE TABLE IF NOT EXISTS sync_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entity_type TEXT,
  entity_id TEXT,
  op TEXT CHECK (op IN ('create', 'update', 'delete')),
  payload_json TEXT,
  attempt_count INTEGER NOT NULL DEFAULT 0,
  next_attempt_at INTEGER,
  created_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS sync_conflicts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entity_type TEXT,
  entity_id TEXT,
  local_payload TEXT,
  remote_payload TEXT,
  created_at INTEGER,
  resolved_at INTEGER,
  resolution TEXT
)
''',
    '''
CREATE TABLE IF NOT EXISTS achievements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  key TEXT UNIQUE,
  progress INTEGER NOT NULL DEFAULT 0,
  unlocked_at INTEGER,
  seen_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS app_stats (
  key TEXT PRIMARY KEY,
  value_int INTEGER,
  value_text TEXT,
  updated_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS recent_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  kind TEXT CHECK (kind IN ('emoji', 'color', 'font', 'background', 'tag', 'category')),
  value TEXT,
  last_used_at INTEGER
)
''',
    '''
CREATE TABLE IF NOT EXISTS checklist_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  note_id INTEGER NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  item_index INTEGER NOT NULL,
  text TEXT,
  checked INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER
)
''',
  ];

  static const List<String> _indexes = <String>[
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_locks_scope_target '
        'ON locks(scope, IFNULL(target_id, -1))',
    'CREATE INDEX IF NOT EXISTS idx_notes_active '
        'ON notes(deleted_at, archived, pinned, updated_at DESC)',
    'CREATE INDEX IF NOT EXISTS idx_notes_category ON notes(category_id)',
    'CREATE INDEX IF NOT EXISTS idx_notes_locked ON notes(locked)',
    'CREATE INDEX IF NOT EXISTS idx_notes_favorite ON notes(favorite)',
    'CREATE INDEX IF NOT EXISTS idx_notes_uuid ON notes(uuid)',
    'CREATE INDEX IF NOT EXISTS idx_notes_sort ON notes(sort_order)',
    'CREATE INDEX IF NOT EXISTS idx_note_tags_tag ON note_tags(tag_id)',
    'CREATE INDEX IF NOT EXISTS idx_attachments_note ON attachments(note_id)',
    'CREATE INDEX IF NOT EXISTS idx_attachments_kind ON attachments(kind)',
    'CREATE INDEX IF NOT EXISTS idx_attachments_deleted ON attachments(deleted_at)',
    'CREATE INDEX IF NOT EXISTS idx_drawings_note ON drawings(note_id)',
    'CREATE INDEX IF NOT EXISTS idx_note_versions_note '
        'ON note_versions(note_id, created_at DESC)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_due ON reminders(enabled, trigger_at)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_note ON reminders(note_id)',
    'CREATE INDEX IF NOT EXISTS idx_app_widgets_family ON app_widgets(family)',
    'CREATE INDEX IF NOT EXISTS idx_sync_queue_due ON sync_queue(next_attempt_at)',
    'CREATE INDEX IF NOT EXISTS idx_recent_items_kind '
        'ON recent_items(kind, last_used_at DESC)',
    'CREATE INDEX IF NOT EXISTS idx_checklist_note '
        'ON checklist_items(note_id, item_index)',
    'CREATE INDEX IF NOT EXISTS idx_checklist_checked ON checklist_items(checked)',
  ];
}
