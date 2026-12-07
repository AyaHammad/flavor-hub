import 'package:dio/dio.dart';

import '../services/auth_token_store.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required AuthTokenStorage tokenStorage})
    : _tokenStorage = tokenStorage;

  final AuthTokenStorage _tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final path = options.uri.path;

    if (path.endsWith('/auth/login') || path.endsWith('/auth/refresh')) {
      options.headers.remove('Authorization');
      handler.next(options);
      return;
    }

    final accessToken = await _tokenStorage.getAccessToken();

    if (accessToken != null && accessToken.trim().isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    } else {
      options.headers.remove('Authorization');
    }

    handler.next(options);
  }
}
