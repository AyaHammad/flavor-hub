
import 'package:dio/dio.dart';

sealed class AppFailure implements Exception {
  const AppFailure();

  factory AppFailure.from(
    DioException e, {
    required String requestLabel,
  }) {
    switch (e.type) {
      case DioExceptionType.connectionError:
        return const NetworkUnreachable();

      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return RequestTimedOut(e.type);

      case DioExceptionType.transformTimeout:
        return const ResponseTransformFailure();

      case DioExceptionType.badCertificate:
        return const SecureConnectionFailure();

      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;

        if (statusCode == 404) {
          return NotFound(statusCode);
        }

        if (statusCode == 429 || (statusCode != null && statusCode >= 500)) {
          return ServerFailure(statusCode);
        }

        return ClientFailure(statusCode);

      case DioExceptionType.cancel:
        return const RequestCancelled();

      case DioExceptionType.unknown:
        return UnknownFailure(e.error is Exception);
    }
  }

  String get userMessage;

  bool get isRetryable;

  int? get statusCode;
}

final class NetworkUnreachable extends AppFailure {
  const NetworkUnreachable();

  @override
  String get userMessage => 'No connection. Check your Wi-Fi.';

  @override
  bool get isRetryable => true;

  @override
  int? get statusCode => null;
}

final class RequestTimedOut extends AppFailure {
  final DioExceptionType type;

  const RequestTimedOut(this.type);

  @override
  String get userMessage => 'The request took too long. Please try again.';

  @override
  bool get isRetryable => true;

  @override
  int? get statusCode => null;
}

final class ResponseTransformFailure extends AppFailure {
  const ResponseTransformFailure();

  @override
  String get userMessage => 'Could not process the server response.';

  @override
  bool get isRetryable => false;

  @override
  int? get statusCode => null;
}

final class SecureConnectionFailure extends AppFailure {
  const SecureConnectionFailure();

  @override
  String get userMessage => 'A secure connection could not be established.';

  @override
  bool get isRetryable => false;

  @override
  int? get statusCode => null;
}

final class NotFound extends AppFailure {
  final int? code;

  const NotFound([this.code]);

  @override
  String get userMessage => 'The requested recipe was not found.';

  @override
  bool get isRetryable => false;

  @override
  int? get statusCode => code;
}

final class ServerFailure extends AppFailure {
  final int? code;

  const ServerFailure(this.code);

  @override
  String get userMessage => code == 429
      ? 'Too many requests. Please wait and try again.'
      : 'The server is temporarily unavailable. Please try again.';

  @override
  bool get isRetryable => true;

  @override
  int? get statusCode => code;
}

final class ClientFailure extends AppFailure {
  final int? code;

  const ClientFailure(this.code);

  @override
  String get userMessage => 'The request could not be completed.';

  @override
  bool get isRetryable => false;

  @override
  int? get statusCode => code;
}

final class RequestCancelled extends AppFailure {
  const RequestCancelled();

  @override
  String get userMessage => '';

  @override
  bool get isRetryable => false;

  @override
  int? get statusCode => null;
}

final class UnknownFailure extends AppFailure {
  final bool hasUnderlyingException;

  const UnknownFailure(this.hasUnderlyingException);

  @override
  String get userMessage => 'Something went wrong. Please try again.';

  @override
  bool get isRetryable => true;

  @override
  int? get statusCode => null;
}
