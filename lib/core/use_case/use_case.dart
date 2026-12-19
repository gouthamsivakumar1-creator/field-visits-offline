/// One business action. Blocs and cubits depend on these, never on
/// repositories directly.
abstract interface class UseCase<R, Params> {
  R call(Params params);
}

final class NoParams {
  const NoParams();
}
