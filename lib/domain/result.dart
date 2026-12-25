/// Outcome of an operation that can fail in an expected way.
///
/// Expected failures are values, not exceptions (see DEVELOPER.md §4.1).
sealed class Result<T, F> {
  const Result();

  /// Whether this is a [Success].
  bool get isSuccess => this is Success<T, F>;
}

/// A successful [Result] carrying [value].
final class Success<T, F> extends Result<T, F> {
  const Success(this.value);

  final T value;
}

/// A failed [Result] carrying [failure].
final class Failure<T, F> extends Result<T, F> {
  const Failure(this.failure);

  final F failure;
}
