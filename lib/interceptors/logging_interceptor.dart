import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final safePath = _redactApiKey(options.path);

      debugPrint('[API] --> ${options.method} $safePath');
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      final safePath = _redactApiKey(response.requestOptions.path);

      debugPrint('[API] <-- ${response.statusCode} $safePath');
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final safePath = _redactApiKey(err.requestOptions.path);

      debugPrint('[API] ERROR ${err.type.name} $safePath');
    }

    handler.next(err);
  }

  String _redactApiKey(String path) {
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;

    final firstSegment = normalizedPath.split('/').first;

    if (firstSegment.isEmpty) {
      return path;
    }

    return normalizedPath.replaceFirst('$firstSegment/', '***/');
  }
}
