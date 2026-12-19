import 'package:bloc_test/bloc_test.dart';
import 'package:field_visits/modules/visits/data/repository/visit_repository_impl.dart';
import 'package:field_visits/modules/visits/domain/entities/visit.dart';
import 'package:field_visits/modules/visits/domain/use_case/log_visit_use_case.dart';
import 'package:field_visits/modules/visits/presentation/cubit/log_visit_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  late InMemoryVisitDataSource local;
  late SpySyncService sync;

  setUp(() {
    local = InMemoryVisitDataSource();
    sync = SpySyncService();
  });

  LogVisitCubit build() => LogVisitCubit(
    logVisit: LogVisitUseCase(
      repository: VisitRepositoryImpl(
        local: local,
        remote: ScriptedRemoteDataSource(),
      ),
      sync: sync,
    ),
  );

  Future<void> fillAndSave(LogVisitCubit c) async {
    c.shopNameChanged('Corner Store');
    c.outcomeChanged(VisitOutcome.followUpNeeded);
    c.noteChanged('Back Tuesday');
    await c.save();
  }

  const filled = LogVisitState(
    shopName: 'Corner Store',
    outcome: VisitOutcome.followUpNeeded,
    note: 'Back Tuesday',
  );

  blocTest<LogVisitCubit, LogVisitState>(
    'saving an empty form shows errors and saves nothing',
    build: build,
    act: (c) => c.save(),
    expect: () => [const LogVisitState(showErrors: true)],
    verify: (c) {
      expect(c.state.shopNameError, isNotNull);
      expect(c.state.outcomeError, isNotNull);
      expect(local.rows, isEmpty);
      expect(sync.calls, isEmpty);
    },
  );

  blocTest<LogVisitCubit, LogVisitState>(
    'a valid form emits [saving, success] and saves on the phone',
    build: build,
    act: fillAndSave,
    skip: 3,
    expect: () => [
      filled.copyWith(status: LogVisitStatus.saving),
      filled.copyWith(status: LogVisitStatus.success),
    ],
    verify: (_) {
      expect(local.rows.values.single.shopName, 'Corner Store');
      expect(sync.calls, [false]);
    },
  );

  blocTest<LogVisitCubit, LogVisitState>(
    'a storage failure emits [saving, failure] with a message',
    build: build,
    setUp: () => local.failWrites = true,
    act: fillAndSave,
    skip: 3,
    expect: () => [
      filled.copyWith(status: LogVisitStatus.saving),
      filled.copyWith(
        status: LogVisitStatus.failure,
        errorMessage: 'Could not save on this phone',
      ),
    ],
  );
}
