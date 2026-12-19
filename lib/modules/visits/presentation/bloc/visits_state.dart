part of 'visits_bloc.dart';

enum VisitsStatus { loading, success, failure }

final class VisitsState extends Equatable {
  const VisitsState({
    this.status = VisitsStatus.loading,
    this.visits = const [],
    this.isSyncing = false,
  });

  final VisitsStatus status;
  final List<Visit> visits;

  /// A user-requested sync is running.
  final bool isSyncing;

  int get unsyncedCount => visits.where((v) => v.needsSync).length;

  VisitsState copyWith({
    VisitsStatus? status,
    List<Visit>? visits,
    bool? isSyncing,
  }) {
    return VisitsState(
      status: status ?? this.status,
      visits: visits ?? this.visits,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }

  @override
  List<Object?> get props => [status, visits, isSyncing];
}
