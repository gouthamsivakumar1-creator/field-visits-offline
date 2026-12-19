import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repository/visit_repository.dart';
import '../api/data_source/visit_remote_data_source.dart';
import '../local/data_source/visit_local_data_source.dart';

class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl({
    required this._local,
    required this._remote,
    this._clock = systemClock,
    this._uuid = const Uuid(),
  });

  final VisitLocalDataSource _local;
  final VisitRemoteDataSource _remote;
  final Clock _clock;
  final Uuid _uuid;

  /// Pinged after every write so watchers re-read from the database.
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Visit>> watchTodayVisits() {
    late final StreamController<List<Visit>> controller;
    StreamSubscription<void>? changesSub;
    var reads = Future<void>.value();

    // Reads are chained so results arrive in order, and the change listener
    // is attached before the first read so no write can slip in between.
    void refresh() {
      reads = reads.then((_) async {
        try {
          final visits = await _todayVisits();
          if (!controller.isClosed) controller.add(visits);
        } catch (error, stack) {
          if (!controller.isClosed) controller.addError(error, stack);
        }
      });
    }

    controller = StreamController<List<Visit>>(
      onListen: () {
        changesSub = _changes.stream.listen((_) => refresh());
        refresh();
      },
      onCancel: () => changesSub?.cancel(),
    );
    return controller.stream;
  }

  Future<List<Visit>> _todayVisits() {
    final now = _clock();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return _local.visitsCreatedSince(startOfDay);
  }

  @override
  Future<Result<Visit>> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final visit = Visit(
      id: _uuid.v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: _clock(),
    );
    try {
      await _local.insert(visit);
    } catch (_) {
      return const Err(StorageFailure());
    }
    _changes.add(null);
    return Ok(visit);
  }

  @override
  Future<Result<void>> uploadVisit(Visit visit) async {
    try {
      await _remote.upload(visit);
      return const Ok(null);
    } on VisitConnectionException catch (e) {
      return Err(ConnectionFailure(e.message));
    } on VisitServerException catch (e) {
      return Err(ServerFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<List<Visit>> unsyncedVisits() => _local.unsynced();

  @override
  Future<void> saveSyncState(Visit visit) async {
    await _local.update(visit);
    _changes.add(null);
  }

  @override
  Future<void> resetInterruptedSyncs() async {
    await _local.resetSyncingToPending();
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
