import 'package:equatable/equatable.dart';

import '../../../../core/error/result.dart';
import '../../../../core/use_case/use_case.dart';
import '../entities/visit.dart';
import '../repository/visit_repository.dart';
import '../service/visit_sync_service.dart';

final class LogVisitParams extends Equatable {
  const LogVisitParams({
    required this.shopName,
    required this.outcome,
    required this.note,
  });

  final String shopName;
  final VisitOutcome outcome;
  final String note;

  @override
  List<Object?> get props => [shopName, outcome, note];
}

/// Saves the visit on the phone, then nudges the sync engine. The save is
/// what the agent waits for; the upload happens in the background.
class LogVisitUseCase
    implements UseCase<Future<Result<Visit>>, LogVisitParams> {
  const LogVisitUseCase({required this._repository, required this._sync});

  final VisitRepository _repository;
  final VisitSyncService _sync;

  @override
  Future<Result<Visit>> call(LogVisitParams params) async {
    final result = await _repository.logVisit(
      shopName: params.shopName,
      outcome: params.outcome,
      note: params.note,
    );
    if (result is Ok<Visit>) {
      // Fire and forget: if it fails, the visit stays queued for retry.
      _sync.syncNow();
    }
    return result;
  }
}
