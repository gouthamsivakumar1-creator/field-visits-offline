part of 'log_visit_cubit.dart';

enum LogVisitStatus { initial, saving, success, failure }

final class LogVisitState extends Equatable {
  const LogVisitState({
    this.shopName = '',
    this.outcome,
    this.note = '',
    this.status = LogVisitStatus.initial,
    this.showErrors = false,
    this.errorMessage,
  });

  final String shopName;
  final VisitOutcome? outcome;
  final String note;
  final LogVisitStatus status;

  /// Field errors appear only after the first save attempt, not while typing.
  final bool showErrors;
  final String? errorMessage;

  String? get shopNameError =>
      showErrors && shopName.trim().isEmpty ? 'Enter the shop name' : null;
  String? get outcomeError =>
      showErrors && outcome == null ? 'Pick an outcome' : null;

  bool get isValid => shopName.trim().isNotEmpty && outcome != null;

  LogVisitState copyWith({
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    LogVisitStatus? status,
    bool? showErrors,
    String? errorMessage,
  }) {
    return LogVisitState(
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      status: status ?? this.status,
      showErrors: showErrors ?? this.showErrors,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    shopName,
    outcome,
    note,
    status,
    showErrors,
    errorMessage,
  ];
}
