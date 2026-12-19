import 'package:equatable/equatable.dart';

/// What happened at the shop.
enum VisitOutcome {
  orderPlaced('Order placed'),
  followUpNeeded('Follow-up needed'),
  notInterested('Not interested'),
  shopClosed('Shop closed');

  const VisitOutcome(this.label);
  final String label;
}

/// Where a visit is on its way to the server.
///
/// pending  -> saved on the phone, not sent yet
/// syncing  -> a request is in flight
/// synced   -> the server confirmed it
/// failed   -> the last attempt failed; a retry is scheduled
enum SyncStatus { pending, syncing, synced, failed }

class Visit extends Equatable {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.nextRetryAt,
  });

  /// Generated on the phone, so a retried upload is idempotent on the server.
  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;

  final SyncStatus syncStatus;
  final int attempts;
  final String? lastError;
  final DateTime? nextRetryAt;

  bool get needsSync => syncStatus != SyncStatus.synced;

  Visit copyWith({
    SyncStatus? syncStatus,
    int? attempts,
    String? lastError,
    DateTime? nextRetryAt,
    bool clearError = false,
  }) {
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      attempts: attempts ?? this.attempts,
      lastError: clearError ? null : (lastError ?? this.lastError),
      nextRetryAt: clearError ? null : (nextRetryAt ?? this.nextRetryAt),
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopName,
    outcome,
    note,
    createdAt,
    syncStatus,
    attempts,
    lastError,
    nextRetryAt,
  ];
}
