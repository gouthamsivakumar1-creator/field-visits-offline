import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/visit.dart';
import '../../domain/use_case/log_visit_use_case.dart';

part 'log_visit_state.dart';

/// A plain form with one action, so a Cubit is enough (see the Cubit skill).
class LogVisitCubit extends Cubit<LogVisitState> {
  LogVisitCubit({required this._logVisit}) : super(const LogVisitState());

  final LogVisitUseCase _logVisit;

  void shopNameChanged(String value) =>
      emit(state.copyWith(shopName: value, status: LogVisitStatus.initial));

  void outcomeChanged(VisitOutcome value) =>
      emit(state.copyWith(outcome: value, status: LogVisitStatus.initial));

  void noteChanged(String value) =>
      emit(state.copyWith(note: value, status: LogVisitStatus.initial));

  Future<void> save() async {
    if (state.status == LogVisitStatus.saving) return;
    if (!state.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: LogVisitStatus.saving));

    final result = await _logVisit(
      LogVisitParams(
        shopName: state.shopName,
        outcome: state.outcome!,
        note: state.note,
      ),
    );
    if (isClosed) return;

    switch (result) {
      case Ok():
        emit(state.copyWith(status: LogVisitStatus.success));
      case Err(:final failure):
        emit(
          state.copyWith(
            status: LogVisitStatus.failure,
            errorMessage: failure.message,
          ),
        );
    }
  }
}
