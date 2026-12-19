import 'dart:collection';

import 'package:field_visits/modules/visits/data/api/data_source/visit_remote_data_source.dart';
import 'package:field_visits/modules/visits/data/local/data_source/visit_local_data_source.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:field_visits/modules/visits/domain/service/visit_sync_service.dart';

/// Same contract as the SQLite source, kept in memory.
class InMemoryVisitDataSource implements VisitLocalDataSource {
  final Map<String, Visit> rows = {};

  /// Set to make every write throw, to test storage failures.
  bool failWrites = false;

  @override
  Future<void> insert(Visit visit) async {
    if (failWrites) throw Exception('disk full');
    if (rows.containsKey(visit.id)) throw StateError('duplicate ${visit.id}');
    rows[visit.id] = visit;
  }

  @override
  Future<void> update(Visit visit) async {
    if (failWrites) throw Exception('disk full');
    rows[visit.id] = visit;
  }

  @override
  Future<List<Visit>> visitsCreatedSince(DateTime from) async =>
      rows.values.where((v) => !v.createdAt.isBefore(from)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<Visit>> unsynced() async =>
      rows.values.where((v) => v.needsSync).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> resetSyncingToPending() async {
    rows.updateAll(
      (_, v) => v.syncStatus == SyncStatus.syncing
          ? v.copyWith(syncStatus: SyncStatus.pending)
          : v,
    );
  }
}

/// A server whose answers are scripted. Queue `null` to accept, or an
/// exception to throw. With an empty script it accepts everything.
class ScriptedRemoteDataSource implements VisitRemoteDataSource {
  final Queue<Exception?> script = Queue();
  final List<String> calls = [];
  final Map<String, Visit> received = {};

  /// Holds every upload until completed, to test overlapping sync calls.
  Future<void>? gate;

  void failNext([int times = 1]) {
    for (var i = 0; i < times; i++) {
      script.add(const VisitServerException('boom'));
    }
  }

  @override
  Future<void> upload(Visit visit) async {
    calls.add(visit.id);
    if (gate != null) await gate;
    final error = script.isEmpty ? null : script.removeFirst();
    if (error != null) throw error;
    received[visit.id] = visit;
  }
}

class SpySyncService implements VisitSyncService {
  final List<bool> calls = [];
  bool started = false;

  /// When set, syncNow does not finish until this completes.
  Future<void>? gate;

  @override
  Future<void> start() async => started = true;

  @override
  Future<void> syncNow({bool force = false}) async {
    calls.add(force);
    if (gate != null) await gate;
  }

  @override
  Future<void> dispose() async {}
}

Visit visitAt(
  DateTime createdAt, {
  String id = 'v1',
  SyncStatus status = SyncStatus.pending,
  int attempts = 0,
  DateTime? nextRetryAt,
}) {
  return Visit(
    id: id,
    shopName: 'Shop $id',
    outcome: VisitOutcome.orderPlaced,
    note: '',
    createdAt: createdAt,
    syncStatus: status,
    attempts: attempts,
    nextRetryAt: nextRetryAt,
  );
}
