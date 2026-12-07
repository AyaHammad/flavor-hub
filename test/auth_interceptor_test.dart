import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/interceptors/auth_interceptor.dart';
import 'package:flavor_hub/services/auth_token_store.dart';

class FakeAuthTokenStorage implements AuthTokenStorage {
  FakeAuthTokenStorage({this.accessToken});

  final String? accessToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<void> clearTokens() async {}
}

void main() {
  test('adds access token to Authorization header', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example/'));

    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: FakeAuthTokenStorage(accessToken: 'my-test-token'),
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.headers['Authorization'], 'Bearer my-test-token');

          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'success': true},
            ),
          );
        },
      ),
    );

    try {
      await dio.get('test');
    } finally {
      dio.close();
    }
  });

  test('does not add Authorization header without access token', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example/'));

    dio.interceptors.add(AuthInterceptor(tokenStorage: FakeAuthTokenStorage()));

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.headers.containsKey('Authorization'), isFalse);

          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'success': true},
            ),
          );
        },
      ),
    );

    try {
      await dio.get('test');
    } finally {
      dio.close();
    }
  });
}
