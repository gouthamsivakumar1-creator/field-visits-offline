/// Background engine that pushes unsynced visits to the server until they
/// stick. Implemented in the data layer.
abstract interface class VisitSyncService {
  /// Recovers interrupted syncs, starts watching the network, and runs a
  /// first pass.
  Future<void> start();

  /// Runs a sync pass. With [force], visits still waiting out their retry
  /// backoff are sent right away.
  Future<void> syncNow({bool force = false});

  Future<void> dispose();
}
