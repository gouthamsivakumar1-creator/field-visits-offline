import 'package:get_it/get_it.dart';

import '../../core/clock/clock.dart';
import '../../core/network/network_status.dart';
import 'data/api/data_source/visit_remote_data_source.dart';
import 'data/api/data_source/visit_remote_data_source_fake.dart';
import 'data/local/data_source/visit_local_data_source.dart';
import 'data/local/data_source/visit_local_data_source_impl.dart';
import 'data/repository/visit_repository_impl.dart';
import 'data/sync/visit_sync_service_impl.dart';
import 'domain/repository/visit_repository.dart';
import 'domain/service/visit_sync_service.dart';
import 'domain/use_case/log_visit_use_case.dart';
import 'domain/use_case/sync_visits_use_case.dart';
import 'domain/use_case/watch_today_visits_use_case.dart';
import 'presentation/bloc/visits_bloc.dart';
import 'presentation/cubit/log_visit_cubit.dart';

final _sl = GetIt.instance;

/// The database, repository and sync engine are shared by every screen and
/// must outlive them, so they are app-wide singletons.
Future<void> registerVisitsDependencies(GetIt sl) async {
  final local = await VisitLocalDataSourceImpl.open();

  sl
    ..registerSingleton<VisitLocalDataSource>(local)
    ..registerLazySingleton<VisitRemoteDataSource>(
      () => VisitRemoteDataSourceFake(network: sl<NetworkStatus>()),
    )
    ..registerLazySingleton<VisitRepository>(
      () => VisitRepositoryImpl(
        local: sl<VisitLocalDataSource>(),
        remote: sl<VisitRemoteDataSource>(),
        clock: sl<Clock>(),
      ),
    )
    ..registerLazySingleton<VisitSyncService>(
      () => VisitSyncServiceImpl(
        repository: sl<VisitRepository>(),
        network: sl<NetworkStatus>(),
        clock: sl<Clock>(),
      ),
    );
}

// Screen-scoped factories: a fresh bloc/cubit each time.

VisitsBloc createVisitsBloc() => VisitsBloc(
  watchTodayVisits: WatchTodayVisitsUseCase(repository: _sl<VisitRepository>()),
  syncVisits: SyncVisitsUseCase(sync: _sl<VisitSyncService>()),
);

LogVisitCubit createLogVisitCubit() => LogVisitCubit(
  logVisit: LogVisitUseCase(
    repository: _sl<VisitRepository>(),
    sync: _sl<VisitSyncService>(),
  ),
);
