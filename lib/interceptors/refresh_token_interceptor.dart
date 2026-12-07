import 'package:dio/dio.dart';

import '../services/auth_token_store.dart';

class RefreshTokenInterceptor extends QueuedInterceptorsWrapper {
  RefreshTokenInterceptor({
    required Dio dio,
    required AuthTokenStorage tokenStorage,
    Dio? refreshDio,
  }) : this._(
         logic: _RefreshTokenLogic(
           dio: dio,
           tokenStorage: tokenStorage,
           refreshDio: refreshDio,
         ),
       );

  RefreshTokenInterceptor._({required _RefreshTokenLogic logic})
    : super(onError: logic.onError);
}

class _RefreshTokenLogic {
  _RefreshTokenLogic({
    required Dio dio,
    required AuthTokenStorage tokenStorage,
    Dio? refreshDio,
  }) : _dio = dio,
       _tokenStorage = tokenStorage,
       _refreshDio =
           refreshDio ??
           Dio(
             BaseOptions(
               baseUrl: 'https://dummyjson.com/',
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 10),
               sendTimeout: const Duration(seconds: 10),
               responseType: ResponseType.json,
               headers: const {
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
               },
             ),
           );

  final Dio _dio;
  final AuthTokenStorage _tokenStorage;
  final Dio _refreshDio;

  static const _retriedKey = 'auth_request_retried';

  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final path = request.uri.path;

    if (err.response?.statusCode != 401 ||
        request.extra[_retriedKey] == true ||
        path.endsWith('/auth/login') ||
        path.endsWith('/auth/refresh')) {
      handler.next(err);
      return;
    }

    try {
      final currentAccessToken = await _tokenStorage.getAccessToken();
      final failedAuthorization = request.headers['Authorization'];

      String? newAccessToken;

      if (currentAccessToken != null &&
          currentAccessToken.isNotEmpty &&
          failedAuthorization != 'Bearer $currentAccessToken') {
        newAccessToken = currentAccessToken;
      } else {
        newAccessToken = await _refreshTokens();
      }

      if (newAccessToken == null || newAccessToken.isEmpty) {
        handler.next(err);
        return;
      }

      request.headers['Authorization'] = 'Bearer $newAccessToken';
      request.extra[_retriedKey] = true;

      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException {
      handler.next(err);
    } catch (_) {
      handler.next(err);
    }
  }

  Future<String?> _refreshTokens() async {
    final refreshToken = await _tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        'auth/refresh',
        data: {'refreshToken': refreshToken, 'expiresInMins': 30},
      );

      final data = response.data;
      final accessToken = data?['accessToken'];
      final newRefreshToken = data?['refreshToken'];

      if (accessToken is! String ||
          accessToken.isEmpty ||
          newRefreshToken is! String ||
          newRefreshToken.isEmpty) {
        await _tokenStorage.clearTokens();
        return null;
      }

      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
      );

      return accessToken;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        await _tokenStorage.clearTokens();
      }

      return null;
    }
  }
}
