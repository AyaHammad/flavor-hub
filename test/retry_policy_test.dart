import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/core/retry_policy.dart';

void main() {
  group('RetryPolicy.isRetryable', () {
    late RetryPolicy policy;

    setUp(() {
      policy = RetryPolicy(random: Random(1));
    });

    test('retries connection errors', () {
      expect(
        policy.isRetryable(DioExceptionType.connectionError, null),
        isTrue,
      );
    });

    test('retries connection timeouts', () {
      expect(
        policy.isRetryable(DioExceptionType.connectionTimeout, null),
        isTrue,
      );
    });

    test('retries HTTP 429', () {
      expect(policy.isRetryable(DioExceptionType.badResponse, 429), isTrue);
    });

    test('retries server errors from 500 to 599', () {
      expect(policy.isRetryable(DioExceptionType.badResponse, 500), isTrue);

      expect(policy.isRetryable(DioExceptionType.badResponse, 599), isTrue);
    });

    test('does not retry ordinary client errors', () {
      expect(policy.isRetryable(DioExceptionType.badResponse, 400), isFalse);

      expect(policy.isRetryable(DioExceptionType.badResponse, 404), isFalse);
    });

    test('does not retry cancelled requests', () {
      expect(policy.isRetryable(DioExceptionType.cancel, null), isFalse);
    });

    test('does not retry bad certificates', () {
      expect(
        policy.isRetryable(DioExceptionType.badCertificate, null),
        isFalse,
      );
    });
  });

  group('RetryPolicy.backoffFor', () {
    test('returns a positive delay', () {
      final policy = RetryPolicy(random: Random(1));

      final delay = policy.backoffFor(0);

      expect(delay.inMilliseconds, greaterThan(0));
    });

    test('increases delay for later attempts', () {
      final policy = RetryPolicy(random: Random(1));

      final firstDelay = policy.backoffFor(0);
      final secondDelay = policy.backoffFor(1);

      expect(
        secondDelay.inMilliseconds,
        greaterThan(firstDelay.inMilliseconds),
      );
    });

    test('never exceeds maxBackoff', () {
      const maximum = Duration(seconds: 2);

      final policy = RetryPolicy(random: Random(1), maxBackoff: maximum);

      final delay = policy.backoffFor(20);

      expect(delay.inMilliseconds, lessThanOrEqualTo(maximum.inMilliseconds));
    });
  });
}
