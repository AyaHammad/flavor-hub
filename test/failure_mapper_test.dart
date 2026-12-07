import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/core/failure.dart';

void main() {
  group('AppFailure.from', () {
    test('maps connection error to NetworkUnreachable', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionError,
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<NetworkUnreachable>());
      expect(failure.isRetryable, isTrue);
      expect(failure.userMessage, isNotEmpty);
    });

    test('maps timeout to RequestTimedOut', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionTimeout,
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<RequestTimedOut>());
      expect(failure.isRetryable, isTrue);
    });

    test('maps HTTP 404 to NotFound', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 404,
        ),
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<NotFound>());
      expect(failure.statusCode, 404);
      expect(failure.isRetryable, isFalse);
    });

    test('maps HTTP 500 to ServerFailure', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 500,
        ),
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 500);
      expect(failure.isRetryable, isTrue);
    });

    test('maps cancelled request to RequestCancelled', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.cancel,
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<RequestCancelled>());
      expect(failure.isRetryable, isFalse);
      expect(failure.userMessage, isEmpty);
    });

    test('maps HTTP 400 to non-retryable ClientFailure', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 400,
        ),
      );

      final failure = AppFailure.from(error, requestLabel: 'Test request');

      expect(failure, isA<ClientFailure>());
      expect(failure.statusCode, 400);
      expect(failure.isRetryable, isFalse);
    });
  });
}
