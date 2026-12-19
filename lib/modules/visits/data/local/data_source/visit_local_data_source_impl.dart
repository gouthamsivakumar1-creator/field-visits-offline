import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/visit.dart';
import '../mapper/visit_row_mapper.dart';
import 'visit_local_data_source.dart';

/// SQLite storage: survives app restarts and works with no network.
class VisitLocalDataSourceImpl implements VisitLocalDataSource {
  VisitLocalDataSourceImpl._(this._db);

  final Database _db;

  static const _table = 'visits';

  static Future<VisitLocalDataSourceImpl> open() async {
    final path = p.join(await getDatabasesPath(), 'field_visits.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_table (
            id TEXT PRIMARY KEY,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            next_retry_at INTEGER
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_visits_created_at ON $_table (created_at)',
        );
        await db.execute(
          'CREATE INDEX idx_visits_sync_status ON $_table (sync_status)',
        );
      },
    );
    return VisitLocalDataSourceImpl._(db);
  }

  @override
  Future<void> insert(Visit visit) => _db.insert(
    _table,
    visit.toRow(),
    conflictAlgorithm: ConflictAlgorithm.abort,
  );

  @override
  Future<void> update(Visit visit) =>
      _db.update(_table, visit.toRow(), where: 'id = ?', whereArgs: [visit.id]);

  @override
  Future<List<Visit>> visitsCreatedSince(DateTime from) async {
    final rows = await _db.query(
      _table,
      where: 'created_at >= ?',
      whereArgs: [from.millisecondsSinceEpoch],
      orderBy: 'created_at DESC',
    );
    return rows.map(visitFromRow).toList();
  }

  @override
  Future<List<Visit>> unsynced() async {
    final rows = await _db.query(
      _table,
      where: 'sync_status != ?',
      whereArgs: [SyncStatus.synced.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(visitFromRow).toList();
  }

  @override
  Future<void> resetSyncingToPending() => _db.update(
    _table,
    {'sync_status': SyncStatus.pending.name},
    where: 'sync_status = ?',
    whereArgs: [SyncStatus.syncing.name],
  );
}
