import 'package:get_it/get_it.dart';

import '../../modules/visits/visits_dependencies.dart';
import '../clock/clock.dart';
import '../network/network_cubit.dart';
import '../network/network_status.dart';

/// App-wide singletons live here. Screen-scoped blocs and cubits are not
/// registered: each feature's `_dependencies.dart` builds them on demand.
final sl = GetIt.instance;

Future<void> initDependencies() async {
  sl
    ..registerLazySingleton<Clock>(() => systemClock)
    ..registerLazySingleton<SimulatedNetworkStatus>(SimulatedNetworkStatus.new)
    ..registerLazySingleton<NetworkStatus>(() => sl<SimulatedNetworkStatus>());

  await registerVisitsDependencies(sl);
}

NetworkCubit createNetworkCubit() =>
    NetworkCubit(network: sl<SimulatedNetworkStatus>());
