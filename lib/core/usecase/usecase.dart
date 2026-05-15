abstract class UseCase<T, Params> {
  Future<T> call(Params params);
}

/// Use [NoParams] when a use case doesn't require input parameters.
class NoParams {}
