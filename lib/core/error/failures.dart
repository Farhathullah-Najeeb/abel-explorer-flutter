sealed class Failure {
  const Failure(this.message);
  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'No internet connection. Please check your network and try again.',
  ]);
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Something went wrong on our end. Please try again.',
  ]);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested product was not found.']);
}

final class CacheFailure extends Failure {
  const CacheFailure([
    super.message = 'Unable to load cached data from local storage.',
  ]);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'An unexpected error occurred. Please try again.',
  ]);
}
