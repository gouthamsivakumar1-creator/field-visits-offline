import '../../../domain/entities/visit.dart';

/// Storage on the phone. Kept behind an interface so the repository and sync
/// engine can be tested with an in-memory version.
abstract interface class VisitLocalDataSource {
  Future<void> insert(Visit visit);
  Future<void> update(Visit visit);
  Future<List<Visit>> visitsCreatedSince(DateTime from);
  Future<List<Visit>> unsynced();
  Future<void> resetSyncingToPending();
}
