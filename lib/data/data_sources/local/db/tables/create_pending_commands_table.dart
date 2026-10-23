import 'package:sqflite/sqflite.dart';

Future<void> createPendingCommandsTable(DatabaseExecutor db) async {
  // Verify if pending_commands exists and has panel_id column
  final columns = await db.rawQuery("PRAGMA table_info('pending_commands')");
  final hasPanelId = columns.any((col) => col['name'] == 'panel_id');

  if (columns.isNotEmpty && !hasPanelId) {
    // Schema mismatch from old table version - drop and recreate
    await db.execute('DROP TABLE IF EXISTS pending_commands');
  }

  await db.execute('''
    CREATE TABLE IF NOT EXISTS pending_commands (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      panel_id INTEGER NOT NULL,
      command TEXT NOT NULL,
      command_key TEXT NOT NULL,
      status TEXT NOT NULL,
      attempt INTEGER NOT NULL DEFAULT 0,
      max_attempts INTEGER NOT NULL DEFAULT 3,
      priority INTEGER NOT NULL DEFAULT 0,
      last_sent_at INTEGER,
      deadline_at INTEGER,
      created_at INTEGER NOT NULL,
      resolved_at INTEGER,
      FOREIGN KEY (panel_id) REFERENCES site_master (id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE INDEX IF NOT EXISTS idx_pending_commands_panel_status 
    ON pending_commands (panel_id, status)
  ''');

  await db.execute('''
    CREATE INDEX IF NOT EXISTS idx_pending_commands_status_deadline 
    ON pending_commands (status, deadline_at)
  ''');
}
