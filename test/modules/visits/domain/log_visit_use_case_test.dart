import 'package:field_visits/core/error/result.dart';
import 'package:field_visits/modules/visits/data/repository/visit_repository_impl.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:field_visits/modules/visits/domain/use_case/log_visit_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  late InMemoryVisitDataSource local;
  late SpySyncService sync;
  late LogVisitUseCase logVisit;

  setUp(() {
    local = InMemoryVisitDataSource();
    sync = SpySyncService();
    logVisit = LogVisitUseCase(
      repository: VisitRepositoryImpl(
        local: local,
        remote: ScriptedRemoteDataSource(),
      ),
      sync: sync,
    );
  });

  const params = LogVisitParams(
    shopName: 'Corner Store',
    outcome: VisitOutcome.orderPlaced,
    note: '',
  );

  test('saves the visit and asks for a background sync', () async {
    final result = await logVisit(params);

    expect(result, isA<Ok<Visit>>());
    expect(local.rows, hasLength(1));
    expect(sync.calls, [false]);
  });

  test('does not ask for a sync when the save failed', () async {
    local.failWrites = true;

    final result = await logVisit(params);

    expect(result, isA<Err<Visit>>());
    expect(sync.calls, isEmpty);
  });
}
