import 'dart:async';

import 'package:dio/dio.dart';

import '../core/retry_policy.dart';

class RetryInterceptor extends Interceptor {
  RetryInterceptor({required Dio dio, RetryPolicy? policy})
    : _dio = dio,
      _policy = policy ?? RetryPolicy();

  final Dio _dio;
  final RetryPolicy _policy;

  static const String _attemptKey = '_retry_attempt';

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final currentAttempt = (request.extra[_attemptKey] as int?) ?? 0;

    final statusCode = err.response?.statusCode;

    final canRetry = _policy.isRetryable(err.type, statusCode);

    if (!canRetry || currentAttempt + 1 >= _policy.maxAttempts) {
      handler.next(err);
      return;
    }

    var delay = _policy.backoffFor(currentAttempt);

    if (statusCode == 429) {
      final retryAfter = err.response?.headers.value('retry-after');
      final seconds = int.tryParse(retryAfter ?? '');

      if (seconds != null && seconds >= 0) {
        delay = Duration(seconds: seconds);
      }
    }

    final cancelToken = request.cancelToken;

    try {
      if (cancelToken?.isCancelled == true) {
        handler.reject(
          DioException(
            requestOptions: request,
            type: DioExceptionType.cancel,
            error: cancelToken?.cancelError,
            message: 'Request cancelled.',
          ),
        );
        return;
      }

      if (cancelToken == null) {
        await Future<void>.delayed(delay);
      } else {
        final result = await Future.any<Object?>([
          Future<void>.delayed(delay),
          cancelToken.whenCancel,
        ]);

        if (result is DioException || cancelToken.isCancelled) {
          handler.reject(
            result is DioException
                ? result
                : DioException(
                    requestOptions: request,
                    type: DioExceptionType.cancel,
                    error: cancelToken.cancelError,
                    message: 'Request cancelled.',
                  ),
          );
          return;
        }
      }

      if (cancelToken?.isCancelled == true) {
        handler.reject(
          cancelToken!.cancelError ??
              DioException(
                requestOptions: request,
                type: DioExceptionType.cancel,
                message: 'Request cancelled.',
              ),
        );
        return;
      }

      final retryOptions = request.copyWith(
        extra: {...request.extra, _attemptKey: currentAttempt + 1},
      );

      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.reject(retryError);
    } catch (error) {
      handler.reject(
        DioException(
          requestOptions: request,
          error: error,
          message: 'Retry failed.',
        ),
      );
    }
  }
}
