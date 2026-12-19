import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:field_visits/core/network/network_status.dart';
import 'package:field_visits/modules/visits/data/api/data_source/visit_remote_data_source.dart';
import 'package:field_visits/modules/visits/data/repository/visit_repository_impl.dart';
import 'package:field_visits/modules/visits/data/sync/visit_sync_service_impl.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  final start = DateTime(2026, 12, 19, 9);

  late InMemoryVisitDataSource local;
  late ScriptedRemoteDataSource remote;
  late SimulatedNetworkStatus network;

  setUp(() {
    local = InMemoryVisitDataSource();
    remote = ScriptedRemoteDataSource();
    network = SimulatedNetworkStatus();
  });

  /// Builds the service inside a fake clock, so timers and "now" agree.
  VisitSyncServiceImpl build(FakeAsync async) {
    DateTime clock() => start.add(async.elapsed);
    final repository = VisitRepositoryImpl(
      local: local,
      remote: remote,
      clock: clock,
    );
    return VisitSyncServiceImpl(
      repository: repository,
      network: network,
      clock: clock,
    );
  }

  Visit stored(String id) => local.rows[id]!;

  test('sends pending visits and marks them synced', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      local.rows['b'] = visitAt(start, id: 'b');

      build(async).syncNow();
      async.flushMicrotasks();

      expect(remote.received.keys, containsAll(['a', 'b']));
      expect(stored('a').syncStatus, SyncStatus.synced);
      expect(stored('a').attempts, 1);
      expect(stored('b').syncStatus, SyncStatus.synced);
    });
  });

  test('a failed upload is kept and retried after backoff', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      remote.failNext();

      build(async).syncNow();
      async.flushMicrotasks();

      final failed = stored('a');
      expect(failed.syncStatus, SyncStatus.failed);
      expect(failed.attempts, 1);
      expect(failed.lastError, 'boom');
      expect(failed.nextRetryAt, start.add(const Duration(seconds: 2)));

      // Not before the backoff is up...
      async.elapse(const Duration(milliseconds: 1999));
      expect(remote.calls, ['a']);

      // ...and then on its own, no user action.
      async.elapse(const Duration(milliseconds: 1));
      expect(remote.calls, ['a', 'a']);
      expect(stored('a').syncStatus, SyncStatus.synced);
      expect(stored('a').lastError, isNull);
      expect(stored('a').nextRetryAt, isNull);
    });
  });

  test('the failure message comes through the typed failure', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      remote.script.add(const VisitConnectionException('Connection lost'));

      build(async).syncNow();
      async.flushMicrotasks();

      expect(stored('a').lastError, 'Connection lost');
    });
  });

  test('backoff doubles per attempt and is capped', () {
    fakeAsync((async) {
      final sync = build(async);
      expect(sync.backoffFor(1), const Duration(seconds: 2));
      expect(sync.backoffFor(2), const Duration(seconds: 4));
      expect(sync.backoffFor(3), const Duration(seconds: 8));
      expect(sync.backoffFor(20), const Duration(minutes: 5));
    });
  });

  test('keeps retrying through repeated failures without losing the visit', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      remote.failNext(3);

      build(async).syncNow();
      async.elapse(const Duration(seconds: 2 + 4 + 8));

      expect(remote.calls.length, 4);
      expect(stored('a').syncStatus, SyncStatus.synced);
      expect(stored('a').attempts, 4);
    });
  });

  test('offline: nothing is sent; coming back online syncs right away', () {
    fakeAsync((async) {
      network.setOnline(false);
      local.rows['a'] = visitAt(start, id: 'a');

      build(async).start();
      async.elapse(const Duration(minutes: 10));

      expect(remote.calls, isEmpty);
      expect(stored('a').syncStatus, SyncStatus.pending);

      network.setOnline(true);
      async.flushMicrotasks();

      expect(stored('a').syncStatus, SyncStatus.synced);
    });
  });

  test('coming back online skips the backoff wait', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(
        start,
        id: 'a',
        status: SyncStatus.failed,
        attempts: 6,
        nextRetryAt: start.add(const Duration(minutes: 2)),
      );
      network.setOnline(false);
      build(async).start();
      async.flushMicrotasks();

      network.setOnline(true);
      async.flushMicrotasks();

      expect(stored('a').syncStatus, SyncStatus.synced);
    });
  });

  test('a visit not yet due is skipped unless forced', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(
        start,
        id: 'a',
        status: SyncStatus.failed,
        attempts: 3,
        nextRetryAt: start.add(const Duration(minutes: 1)),
      );
      final sync = build(async);

      sync.syncNow();
      async.flushMicrotasks();
      expect(remote.calls, isEmpty);

      sync.syncNow(force: true);
      async.flushMicrotasks();
      expect(remote.calls, ['a']);
    });
  });

  test('a visit stuck in "syncing" after a crash is sent again on start', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a', status: SyncStatus.syncing);

      build(async).start();
      async.flushMicrotasks();

      expect(remote.calls, ['a']);
      expect(stored('a').syncStatus, SyncStatus.synced);
    });
  });

  test('overlapping sync calls never upload the same visit twice', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      final release = Completer<void>();
      remote.gate = release.future;

      final sync = build(async);
      sync.syncNow();
      sync.syncNow();
      sync.syncNow(force: true);
      async.flushMicrotasks();
      expect(remote.calls, ['a']);

      release.complete();
      async.flushMicrotasks();

      expect(remote.calls, ['a']);
      expect(stored('a').syncStatus, SyncStatus.synced);
    });
  });

  test('a visit logged during a sync is picked up by the follow-up pass', () {
    fakeAsync((async) {
      local.rows['a'] = visitAt(start, id: 'a');
      final release = Completer<void>();
      remote.gate = release.future;

      final sync = build(async);
      sync.syncNow();
      async.flushMicrotasks();

      local.rows['b'] = visitAt(start, id: 'b');
      sync.syncNow();
      remote.gate = null;
      release.complete();
      async.flushMicrotasks();

      expect(remote.calls, ['a', 'b']);
      expect(stored('b').syncStatus, SyncStatus.synced);
    });
  });
}
