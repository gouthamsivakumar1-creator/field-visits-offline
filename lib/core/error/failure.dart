import 'package:equatable/equatable.dart';

/// A typed reason something failed. Repositories turn exceptions into these,
/// so the layers above never see raw exceptions.
sealed class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

/// No signal, or the connection dropped mid-request.
final class ConnectionFailure extends Failure {
  const ConnectionFailure([super.message = 'No connection']);
}

/// The server answered with an error.
final class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// The phone's own storage failed.
final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Could not save on this phone']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}
