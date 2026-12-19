import '../../../domain/entities/visit.dart';

/// Thrown when there is no connection or it drops mid-request.
class VisitConnectionException implements Exception {
  const VisitConnectionException([this.message = 'No connection']);
  final String message;

  @override
  String toString() => message;
}

/// Thrown when the server answers with an error.
class VisitServerException implements Exception {
  const VisitServerException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The server the visits are sent to.
abstract interface class VisitRemoteDataSource {
  /// Uploads one visit. Must be idempotent on [Visit.id]: sending the same
  /// visit twice (e.g. the response was lost) must not create a duplicate.
  Future<void> upload(Visit visit);
}
