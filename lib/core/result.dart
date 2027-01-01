/// The outcome of an operation that can fail for an expected reason (network,
/// empty reply, limit reached). Return it instead of throwing across layers.
///
/// ```dart
/// switch (result) {
///   case Success(:final value): show(value);
///   case Failure(:final message): showError(message);
/// }
/// ```
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message);

  /// A message that is safe to show the user.
  final String message;
}
