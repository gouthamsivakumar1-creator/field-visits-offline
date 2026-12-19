import 'failure.dart';

/// The outcome of an operation that can fail: either [Ok] or [Err].
/// Callers `switch` on it, and the compiler makes them handle both.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.data);
  final T data;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}
