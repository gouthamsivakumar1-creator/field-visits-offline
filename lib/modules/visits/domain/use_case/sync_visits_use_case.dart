import '../../../../core/use_case/use_case.dart';
import '../service/visit_sync_service.dart';

final class SyncVisitsParams {
  const SyncVisitsParams({this.force = false});

  /// Skip the retry backoff (the user asked, or the network came back).
  final bool force;
}

class SyncVisitsUseCase implements UseCase<Future<void>, SyncVisitsParams> {
  const SyncVisitsUseCase({required this._sync});

  final VisitSyncService _sync;

  @override
  Future<void> call(SyncVisitsParams params) =>
      _sync.syncNow(force: params.force);
}
