import 'dart:math';

import 'package:dio/dio.dart';

class RetryPolicy {
  RetryPolicy({
    Random? random,
    this.maxAttempts = 3,
    this.maxBackoff = const Duration(seconds: 8),
  }) : _random = random ?? Random();

  final Random _random;

  final int maxAttempts;

  final Duration maxBackoff;

  bool isRetryable(DioExceptionType type, int? statusCode) {
    switch (type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return true;

      case DioExceptionType.badResponse:
        if (statusCode == 429) return true;

        return statusCode != null && statusCode >= 500 && statusCode <= 599;

      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
        return false;
    }
  }

  Duration backoffFor(int attempt) {
    final safeAttempt = attempt.clamp(0, 30).toInt();

    final baseMs = 500 * (1 << safeAttempt);

    final jitterMs = _random.nextInt(baseMs ~/ 5 + 1);

    final delayMs = min(baseMs + jitterMs, maxBackoff.inMilliseconds);

    return Duration(milliseconds: delayMs);
  }
}
