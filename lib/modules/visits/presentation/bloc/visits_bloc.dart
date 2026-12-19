import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/use_case/use_case.dart';
import '../../domain/entities/visit.dart';
import '../../domain/use_case/sync_visits_use_case.dart';
import '../../domain/use_case/watch_today_visits_use_case.dart';

part 'visits_event.dart';
part 'visits_state.dart';

class VisitsBloc extends Bloc<VisitsEvent, VisitsState> {
  VisitsBloc({required this._watchTodayVisits, required this._syncVisits})
    : super(const VisitsState()) {
    // restartable: a second subscription request replaces the first.
    on<VisitsSubscriptionRequested>(
      _onSubscriptionRequested,
      transformer: restartable(),
    );
    // droppable: repeated taps on "Sync now" while one runs are ignored.
    on<VisitsSyncRequested>(_onSyncRequested, transformer: droppable());
  }

  final WatchTodayVisitsUseCase _watchTodayVisits;
  final SyncVisitsUseCase _syncVisits;

  Future<void> _onSubscriptionRequested(
    VisitsSubscriptionRequested event,
    Emitter<VisitsState> emit,
  ) {
    return emit.forEach<List<Visit>>(
      _watchTodayVisits(const NoParams()),
      onData: (visits) =>
          state.copyWith(status: VisitsStatus.success, visits: visits),
      onError: (_, _) => state.copyWith(status: VisitsStatus.failure),
    );
  }

  Future<void> _onSyncRequested(
    VisitsSyncRequested event,
    Emitter<VisitsState> emit,
  ) async {
    emit(state.copyWith(isSyncing: true));
    try {
      // Per-visit progress arrives through the visits stream.
      await _syncVisits(const SyncVisitsParams(force: true));
    } finally {
      emit(state.copyWith(isSyncing: false));
    }
  }
}
