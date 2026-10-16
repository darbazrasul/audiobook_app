import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

/// A recoverable error surfaced to the presentation layer.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Check your internet connection and try again.']);
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'The server had a problem. Please try again.']);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'We couldn\'t find that.']);
}

final class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Cancelled.']);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Couldn\'t read or write local storage.']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}

/// Translates a [DioException] into a user-facing [Failure].
Failure failureFromDio(DioException e) {
  return switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout =>
      const NetworkFailure('The connection timed out.'),
    DioExceptionType.connectionError => const NetworkFailure(),
    DioExceptionType.cancel => const CancelledFailure(),
    DioExceptionType.badResponse => switch (e.response?.statusCode) {
        404 => const NotFoundFailure(),
        final int code when code >= 500 => const ServerFailure(),
        _ => ServerFailure(_messageFrom(e.response?.data) ?? 'Request failed.'),
      },
    _ => UnknownFailure(e.message ?? 'Something went wrong.'),
  };
}

String? _messageFrom(Object? data) {
  if (data is Map && data['message'] is String) return data['message'] as String;
  return null;
}
