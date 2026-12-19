import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:field_visits/modules/visits/data/repository/visit_repository_impl.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:field_visits/modules/visits/domain/use_case/sync_visits_use_case.dart';
import 'package:field_visits/modules/visits/domain/use_case/watch_today_visits_use_case.dart';
import 'package:field_visits/modules/visits/presentation/bloc/visits_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 19, 12);
  late InMemoryVisitDataSource local;
  late VisitRepositoryImpl repository;
  late SpySyncService sync;

  setUp(() {
    local = InMemoryVisitDataSource()
      ..rows['a'] = visitAt(now, id: 'a', status: SyncStatus.synced)
      ..rows['b'] = visitAt(now, id: 'b', status: SyncStatus.failed);
    repository = VisitRepositoryImpl(
      local: local,
      remote: ScriptedRemoteDataSource(),
      clock: () => now,
    );
    sync = SpySyncService();
  });

  VisitsBloc build() => VisitsBloc(
    watchTodayVisits: WatchTodayVisitsUseCase(repository: repository),
    syncVisits: SyncVisitsUseCase(sync: sync),
  );

  blocTest<VisitsBloc, VisitsState>(
    "loads today's visits and counts the unsynced ones",
    build: build,
    act: (b) => b.add(const VisitsSubscriptionRequested()),
    verify: (b) {
      expect(b.state.status, VisitsStatus.success);
      expect(b.state.visits, hasLength(2));
      expect(b.state.unsyncedCount, 1);
    },
  );

  blocTest<VisitsBloc, VisitsState>(
    'shows a status change made by the sync engine',
    build: build,
    act: (b) async {
      b.add(const VisitsSubscriptionRequested());
      await pumpEventQueue();
      await repository.saveSyncState(
        local.rows['b']!.copyWith(syncStatus: SyncStatus.synced),
      );
    },
    verify: (b) => expect(b.state.unsyncedCount, 0),
  );

  blocTest<VisitsBloc, VisitsState>(
    '"Sync now" forces a sync and toggles isSyncing',
    build: build,
    act: (b) => b.add(const VisitsSyncRequested()),
    expect: () => [const VisitsState(isSyncing: true), const VisitsState()],
    verify: (_) => expect(sync.calls, [true]),
  );

  blocTest<VisitsBloc, VisitsState>(
    'repeated "Sync now" taps while syncing are dropped',
    build: build,
    act: (b) async {
      final release = Completer<void>();
      sync.gate = release.future;
      b.add(const VisitsSyncRequested());
      await pumpEventQueue();
      b
        ..add(const VisitsSyncRequested())
        ..add(const VisitsSyncRequested());
      await pumpEventQueue();
      release.complete();
    },
    verify: (_) => expect(sync.calls, [true]),
  );
}
