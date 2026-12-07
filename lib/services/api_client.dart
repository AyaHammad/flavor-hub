import 'package:dio/dio.dart';

import '../interceptors/api_key_interceptor.dart';
import '../interceptors/logging_interceptor.dart';
import '../interceptors/retry_interceptor.dart';
import 'token_store.dart';

class ApiClient {
  late final Dio dio;
  ApiClient({required TokenStore tokenStore}) {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://www.themealdb.com/api/json/v1/',
        connectTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        responseType: ResponseType.json,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        validateStatus: (status) {
          return status != null && status >= 200 && status < 300;
        },
      ),
    );

    dio.interceptors.addAll([
      ApiKeyInterceptor(tokenStore: tokenStore),
      LoggingInterceptor(),
      RetryInterceptor(dio: dio),
    ]);
  }
}
