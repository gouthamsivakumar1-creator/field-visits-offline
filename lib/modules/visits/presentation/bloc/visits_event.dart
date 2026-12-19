part of 'visits_bloc.dart';

sealed class VisitsEvent extends Equatable {
  const VisitsEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening to today's visits in the phone's database.
final class VisitsSubscriptionRequested extends VisitsEvent {
  const VisitsSubscriptionRequested();
}

/// The user tapped "Sync now": push everything, ignoring retry backoff.
final class VisitsSyncRequested extends VisitsEvent {
  const VisitsSyncRequested();
}
