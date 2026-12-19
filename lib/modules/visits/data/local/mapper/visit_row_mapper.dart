import '../../../domain/entities/visit.dart';

/// Converts between [Visit] and a row of the `visits` table.
extension VisitRowMapper on Visit {
  Map<String, Object?> toRow() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome.name,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'sync_status': syncStatus.name,
    'attempts': attempts,
    'last_error': lastError,
    'next_retry_at': nextRetryAt?.millisecondsSinceEpoch,
  };
}

Visit visitFromRow(Map<String, Object?> row) {
  final nextRetry = row['next_retry_at'] as int?;
  return Visit(
    id: row['id']! as String,
    shopName: row['shop_name']! as String,
    outcome: VisitOutcome.values.byName(row['outcome']! as String),
    note: row['note']! as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    syncStatus: SyncStatus.values.byName(row['sync_status']! as String),
    attempts: row['attempts']! as int,
    lastError: row['last_error'] as String?,
    nextRetryAt: nextRetry == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(nextRetry),
  );
}
