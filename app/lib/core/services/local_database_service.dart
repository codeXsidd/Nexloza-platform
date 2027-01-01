import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

const _dbVersion = 1;
const _dbName = 'nexloza_cache.db';

class LocalDatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cached_projects (
        id TEXT PRIMARY KEY,
        organization_id TEXT NOT NULL,
        data TEXT NOT NULL,
        cached_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cached_devices (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        data TEXT NOT NULL,
        cached_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cached_dashboards (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        data TEXT NOT NULL,
        cached_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cached_telemetry (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        device_id TEXT NOT NULL,
        sensor_key TEXT NOT NULL,
        value_numeric REAL,
        value_text TEXT,
        recorded_at INTEGER NOT NULL,
        cached_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pending_commands (
        id TEXT PRIMARY KEY,
        device_id TEXT NOT NULL,
        command_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        retry_count INTEGER DEFAULT 0,
        status TEXT DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_metadata (
        table_name TEXT PRIMARY KEY,
        last_synced_at INTEGER NOT NULL,
        record_count INTEGER DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_devices_project ON cached_devices(project_id)',
    );
    await db.execute(
      'CREATE INDEX idx_dashboards_project ON cached_dashboards(project_id)',
    );
    await db.execute(
      'CREATE INDEX idx_telemetry_device ON cached_telemetry(device_id, sensor_key)',
    );
    await db.execute(
      'CREATE INDEX idx_pending_status ON pending_commands(status)',
    );
  }

  // ── Projects ──

  Future<void> cacheProjects(
    String orgId,
    List<Map<String, dynamic>> projects,
  ) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    batch.delete(
      'cached_projects',
      where: 'organization_id = ?',
      whereArgs: [orgId],
    );
    for (final p in projects) {
      batch.insert('cached_projects', {
        'id': p['id'],
        'organization_id': orgId,
        'data': _encode(p),
        'cached_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _updateSyncMeta(db, 'cached_projects', projects.length);
  }

  Future<List<Map<String, dynamic>>> getCachedProjects(String orgId) async {
    final db = await database;
    final rows = await db.query(
      'cached_projects',
      where: 'organization_id = ?',
      whereArgs: [orgId],
    );
    return rows.map((r) => _decode(r['data'] as String)).toList();
  }

  // ── Devices ──

  Future<void> cacheDevices(
    String projectId,
    List<Map<String, dynamic>> devices,
  ) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    batch.delete(
      'cached_devices',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    for (final d in devices) {
      batch.insert('cached_devices', {
        'id': d['id'],
        'project_id': projectId,
        'data': _encode(d),
        'cached_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _updateSyncMeta(db, 'cached_devices', devices.length);
  }

  Future<List<Map<String, dynamic>>> getCachedDevices(String projectId) async {
    final db = await database;
    final rows = await db.query(
      'cached_devices',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    return rows.map((r) => _decode(r['data'] as String)).toList();
  }

  // ── Dashboards ──

  Future<void> cacheDashboards(
    String projectId,
    List<Map<String, dynamic>> dashboards,
  ) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    batch.delete(
      'cached_dashboards',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    for (final d in dashboards) {
      batch.insert('cached_dashboards', {
        'id': d['id'],
        'project_id': projectId,
        'data': _encode(d),
        'cached_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _updateSyncMeta(db, 'cached_dashboards', dashboards.length);
  }

  Future<List<Map<String, dynamic>>> getCachedDashboards(
    String projectId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cached_dashboards',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    return rows.map((r) => _decode(r['data'] as String)).toList();
  }

  // ── Telemetry ──

  Future<void> cacheTelemetry(
    String deviceId,
    String sensorKey,
    double? numericValue,
    String? textValue,
  ) async {
    final db = await database;
    await db.insert('cached_telemetry', {
      'device_id': deviceId,
      'sensor_key': sensorKey,
      'value_numeric': numericValue,
      'value_text': textValue,
      'recorded_at': DateTime.now().millisecondsSinceEpoch,
      'cached_at': DateTime.now().millisecondsSinceEpoch,
    });
    await _pruneOldTelemetry(db, deviceId, sensorKey);
  }

  Future<List<Map<String, dynamic>>> getCachedTelemetry(
    String deviceId,
    String sensorKey, {
    int limit = 100,
  }) async {
    final db = await database;
    return db.query(
      'cached_telemetry',
      where: 'device_id = ? AND sensor_key = ?',
      whereArgs: [deviceId, sensorKey],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
  }

  Future<void> _pruneOldTelemetry(
    Database db,
    String deviceId,
    String sensorKey,
  ) async {
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM cached_telemetry WHERE device_id = ? AND sensor_key = ?',
            [deviceId, sensorKey],
          ),
        ) ??
        0;
    if (count > 500) {
      await db.rawDelete(
        '''
        DELETE FROM cached_telemetry WHERE id IN (
          SELECT id FROM cached_telemetry
          WHERE device_id = ? AND sensor_key = ?
          ORDER BY recorded_at ASC LIMIT ?
        )
      ''',
        [deviceId, sensorKey, count - 500],
      );
    }
  }

  // ── Pending Commands ──

  Future<void> enqueuePendingCommand(
    String id,
    String deviceId,
    String commandType,
    String payload,
  ) async {
    final db = await database;
    await db.insert('pending_commands', {
      'id': id,
      'device_id': deviceId,
      'command_type': commandType,
      'payload': payload,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'status': 'pending',
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Map<String, dynamic>>> getPendingCommands() async {
    final db = await database;
    return db.query(
      'pending_commands',
      where: "status = 'pending'",
      orderBy: 'created_at ASC',
    );
  }

  Future<void> markCommandSent(String id) async {
    final db = await database;
    await db.update(
      'pending_commands',
      {'status': 'sent'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markCommandFailed(String id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE pending_commands SET retry_count = retry_count + 1, status = CASE WHEN retry_count >= 4 THEN \'failed\' ELSE \'pending\' END WHERE id = ?',
      [id],
    );
  }

  Future<void> clearCompletedCommands() async {
    final db = await database;
    await db.delete('pending_commands', where: "status IN ('sent', 'failed')");
  }

  // ── Sync Metadata ──

  Future<DateTime?> lastSyncTime(String tableName) async {
    final db = await database;
    final rows = await db.query(
      'sync_metadata',
      where: 'table_name = ?',
      whereArgs: [tableName],
    );
    if (rows.isEmpty) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      rows.first['last_synced_at'] as int,
    );
  }

  Future<Map<String, DateTime>> allSyncTimes() async {
    final db = await database;
    final rows = await db.query('sync_metadata');
    return {
      for (final r in rows)
        r['table_name'] as String: DateTime.fromMillisecondsSinceEpoch(
          r['last_synced_at'] as int,
        ),
    };
  }

  Future<void> _updateSyncMeta(Database db, String tableName, int count) async {
    await db.insert('sync_metadata', {
      'table_name': tableName,
      'last_synced_at': DateTime.now().millisecondsSinceEpoch,
      'record_count': count,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ── Housekeeping ──

  Future<void> clearAllCaches() async {
    final db = await database;
    await db.delete('cached_projects');
    await db.delete('cached_devices');
    await db.delete('cached_dashboards');
    await db.delete('cached_telemetry');
    await db.delete('sync_metadata');
  }

  Future<Map<String, int>> cacheStats() async {
    final db = await database;
    return {
      'projects':
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM cached_projects'),
          ) ??
          0,
      'devices':
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM cached_devices'),
          ) ??
          0,
      'dashboards':
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM cached_dashboards'),
          ) ??
          0,
      'telemetry':
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM cached_telemetry'),
          ) ??
          0,
      'pending_commands':
          Sqflite.firstIntValue(
            await db.rawQuery(
              "SELECT COUNT(*) FROM pending_commands WHERE status = 'pending'",
            ),
          ) ??
          0,
    };
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  String _encode(Map<String, dynamic> data) => json.encode(data);

  Map<String, dynamic> _decode(String encoded) =>
      json.decode(encoded) as Map<String, dynamic>;
}

final localDatabaseProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService();
});
