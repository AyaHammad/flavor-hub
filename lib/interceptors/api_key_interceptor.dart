import 'package:dio/dio.dart';

import '../services/token_store.dart';

class ApiKeyInterceptor extends Interceptor {
  ApiKeyInterceptor({required TokenStore tokenStore})
    : _tokenStore = tokenStore;

  final TokenStore _tokenStore;

  static const String defaultApiKey = '1';

  static const String _keyAppliedFlag = '_api_key_applied';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[_keyAppliedFlag] == true) {
      handler.next(options);
      return;
    }

    final apiKey = _tokenStore.apiKey.trim();

    if (apiKey.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          message: 'The API key is missing.',
        ),
      );
      return;
    }

    final path = options.path.startsWith('/')
        ? options.path.substring(1)
        : options.path;

    options.path = '${Uri.encodeComponent(apiKey)}/$path';
    options.extra[_keyAppliedFlag] = true;

    handler.next(options);
  }
}
