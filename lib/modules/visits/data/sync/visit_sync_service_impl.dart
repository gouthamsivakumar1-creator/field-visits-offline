import 'dart:async';
import 'dart:math';

import '../../../../core/clock/clock.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/network_status.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repository/visit_repository.dart';
import '../../domain/service/visit_sync_service.dart';

/// Pushes unsynced visits to the server, in the background, until they stick.
///
/// A sync pass runs when:
///  * the service starts (picks up anything left from a previous session),
///  * a visit is logged,
///  * the network comes back,
///  * a failed visit's backoff timer fires,
///  * the user taps "Sync now".
///
/// Failed uploads are retried with exponential backoff (2s, 4s, 8s ... capped
/// at [maxBackoff]). Visits are never dropped: they stay in the queue until
/// the server accepts them.
class VisitSyncServiceImpl implements VisitSyncService {
  VisitSyncServiceImpl({
    required this._repository,
    required this._network,
    this._clock = systemClock,
    this.baseBackoff = const Duration(seconds: 2),
    this.maxBackoff = const Duration(minutes: 5),
  });

  final VisitRepository _repository;
  final NetworkStatus _network;
  final Clock _clock;
  final Duration baseBackoff;
  final Duration maxBackoff;

  StreamSubscription<bool>? _networkSub;
  Timer? _retryTimer;

  Future<void>? _running;
  bool _rerunRequested = false;
  bool _rerunForced = false;

  @override
  Future<void> start() async {
    await _repository.resetInterruptedSyncs();
    _networkSub = _network.onChange.listen((online) {
      if (online) syncNow(force: true);
    });
    await syncNow();
  }

  /// Delay before retry number [attempts] (1-based).
  Duration backoffFor(int attempts) {
    final factor = pow(2, max(0, attempts - 1)).toInt();
    final delay = baseBackoff * factor;
    return delay > maxBackoff ? maxBackoff : delay;
  }

  /// Calls made while a pass is running are coalesced into one follow-up
  /// pass, so two passes never upload the same visit at once.
  @override
  Future<void> syncNow({bool force = false}) {
    final running = _running;
    if (running != null) {
      _rerunRequested = true;
      _rerunForced = _rerunForced || force;
      return running;
    }
    final run = _runUntilIdle(force).whenComplete(() => _running = null);
    _running = run;
    return run;
  }

  Future<void> _runUntilIdle(bool force) async {
    var forceThisPass = force;
    do {
      _rerunRequested = false;
      _rerunForced = false;
      await _pass(forceThisPass);
      forceThisPass = _rerunForced;
    } while (_rerunRequested);
    await _scheduleNextRetry();
  }

  Future<void> _pass(bool force) async {
    if (!_network.isOnline) return;
    _retryTimer?.cancel();

    final now = _clock();
    final queue = await _repository.unsyncedVisits();
    for (final visit in queue) {
      if (!_network.isOnline) return;
      final due = visit.nextRetryAt == null || !visit.nextRetryAt!.isAfter(now);
      if (!force && !due) continue;
      await _upload(visit);
    }
  }

  Future<void> _upload(Visit visit) async {
    await _repository.saveSyncState(
      visit.copyWith(syncStatus: SyncStatus.syncing),
    );
    final attempts = visit.attempts + 1;
    final next = switch (await _repository.uploadVisit(visit)) {
      Ok() => visit.copyWith(
        syncStatus: SyncStatus.synced,
        attempts: attempts,
        clearError: true,
      ),
      Err(:final failure) => visit.copyWith(
        syncStatus: SyncStatus.failed,
        attempts: attempts,
        lastError: failure.message,
        nextRetryAt: _clock().add(backoffFor(attempts)),
      ),
    };
    await _repository.saveSyncState(next);
  }

  /// Arms a single timer for the earliest failed visit that is waiting.
  Future<void> _scheduleNextRetry() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    if (!_network.isOnline) return; // the network listener will wake us up

    final waiting = (await _repository.unsyncedVisits())
        .map((v) => v.nextRetryAt)
        .whereType<DateTime>()
        .toList();
    if (waiting.isEmpty) return;

    final earliest = waiting.reduce((a, b) => a.isBefore(b) ? a : b);
    var delay = earliest.difference(_clock());
    if (delay.isNegative) delay = Duration.zero;
    _retryTimer = Timer(delay, syncNow);
  }

  @override
  Future<void> dispose() async {
    _retryTimer?.cancel();
    await _networkSub?.cancel();
  }
}
