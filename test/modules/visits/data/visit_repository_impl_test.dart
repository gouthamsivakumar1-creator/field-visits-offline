import 'package:field_visits/core/error/failure.dart';
import 'package:field_visits/core/error/result.dart';
import 'package:field_visits/modules/visits/data/api/data_source/visit_remote_data_source.dart';
import 'package:field_visits/modules/visits/data/repository/visit_repository_impl.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 19, 15);
  late InMemoryVisitDataSource local;
  late ScriptedRemoteDataSource remote;
  late VisitRepositoryImpl repository;

  setUp(() {
    local = InMemoryVisitDataSource();
    remote = ScriptedRemoteDataSource();
    repository = VisitRepositoryImpl(
      local: local,
      remote: remote,
      clock: () => now,
    );
  });

  group('logVisit', () {
    test('saves locally as pending, trimmed, with a unique id', () async {
      final a = await repository.logVisit(
        shopName: '  Corner Store ',
        outcome: VisitOutcome.orderPlaced,
        note: ' paid cash ',
      );
      final b = await repository.logVisit(
        shopName: 'Corner Store',
        outcome: VisitOutcome.orderPlaced,
        note: '',
      );

      final first = (a as Ok<Visit>).data;
      expect(first.id, isNot((b as Ok<Visit>).data.id));
      expect(local.rows[first.id]!.syncStatus, SyncStatus.pending);
      expect(local.rows[first.id]!.shopName, 'Corner Store');
      expect(local.rows[first.id]!.note, 'paid cash');
    });

    test('returns a StorageFailure when the database write fails', () async {
      local.failWrites = true;

      final result = await repository.logVisit(
        shopName: 'Corner Store',
        outcome: VisitOutcome.orderPlaced,
        note: '',
      );

      expect(result, isA<Err<Visit>>());
      expect((result as Err<Visit>).failure, isA<StorageFailure>());
    });
  });

  group('uploadVisit maps exceptions to typed failures', () {
    final visit = visitAt(now);

    Future<Failure?> failureFor(Exception? error) async {
      if (error != null) remote.script.add(error);
      return switch (await repository.uploadVisit(visit)) {
        Ok() => null,
        Err(:final failure) => failure,
      };
    }

    test('success', () async => expect(await failureFor(null), isNull));

    test('connection', () async {
      expect(
        await failureFor(const VisitConnectionException()),
        const ConnectionFailure(),
      );
    });

    test('server', () async {
      expect(
        await failureFor(const VisitServerException('500')),
        const ServerFailure('500'),
      );
    });

    test('unknown', () async {
      expect(await failureFor(Exception('?')), const UnknownFailure());
    });
  });

  test("today's list excludes earlier days and updates on change", () async {
    local.rows['old'] = visitAt(
      now.subtract(const Duration(days: 1)),
      id: 'old',
    );
    local.rows['early'] = visitAt(DateTime(2026, 12, 19, 0, 5), id: 'early');

    final emissions = <List<String>>[];
    final sub = repository.watchTodayVisits().listen(
      (visits) => emissions.add(visits.map((v) => v.id).toList()),
    );
    await pumpEventQueue();

    final logged = await repository.logVisit(
      shopName: 'New',
      outcome: VisitOutcome.shopClosed,
      note: '',
    );
    await pumpEventQueue();

    expect(emissions.first, ['early']);
    expect(emissions.last, [(logged as Ok<Visit>).data.id, 'early']);
    await sub.cancel();
  });
}
