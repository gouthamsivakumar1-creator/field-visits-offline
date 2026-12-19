import '../../../../core/error/result.dart';
import '../entities/visit.dart';

/// The single source of truth for visits is the phone's database. The UI only
/// reads from there; the server is reached through [uploadVisit] alone.
abstract interface class VisitRepository {
  /// Emits today's visits (newest first) now and after every change.
  Stream<List<Visit>> watchTodayVisits();

  /// Saves a new visit on the phone. Never touches the network, so it works
  /// without signal.
  Future<Result<Visit>> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  });

  /// Sends one visit to the server.
  Future<Result<void>> uploadVisit(Visit visit);

  Future<List<Visit>> unsyncedVisits();

  Future<void> saveSyncState(Visit visit);

  /// A visit left `syncing` means the app died mid-request. Put those back in
  /// the queue so they are sent again.
  Future<void> resetInterruptedSyncs();
}
