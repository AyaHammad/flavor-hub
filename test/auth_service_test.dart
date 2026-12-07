import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/services/auth_api_client.dart';
import 'package:flavor_hub/services/auth_service.dart';
import 'package:flavor_hub/services/auth_token_store.dart';

class FakeAuthTokenStorage implements AuthTokenStorage {
  String? accessToken;
  String? refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }
}

void main() {
  late FakeAuthTokenStorage tokenStorage;
  late Dio dio;
  late AuthService authService;

  setUp(() {
    tokenStorage = FakeAuthTokenStorage();

    dio = Dio(BaseOptions(baseUrl: 'https://test.example/'));

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.responseType = ResponseType.json;
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'accessToken': 'test-access-token',
                'refreshToken': 'test-refresh-token',
              },
            ),
          );
        },
      ),
    );

    authService = AuthService(
      apiClient: AuthApiClient(dio: dio),
      tokenStore: tokenStorage,
    );
  });

  tearDown(() {
    dio.close();
  });

  test('login saves both tokens', () async {
    await authService.login(username: 'test-user', password: 'test-password');

    expect(tokenStorage.accessToken, 'test-access-token');
    expect(tokenStorage.refreshToken, 'test-refresh-token');
  });

  test('logout clears both tokens', () async {
    tokenStorage.accessToken = 'old-access-token';
    tokenStorage.refreshToken = 'old-refresh-token';

    await authService.logout();

    expect(tokenStorage.accessToken, isNull);
    expect(tokenStorage.refreshToken, isNull);
  });

  test('login throws when tokens are missing', () async {
    dio.interceptors.clear();

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'username': 'test-user'},
            ),
          );
        },
      ),
    );

    expect(
      () => authService.login(username: 'test-user', password: 'test-password'),
      throwsA(isA<FormatException>()),
    );

    await Future<void>.delayed(Duration.zero);

    expect(tokenStorage.accessToken, isNull);
    expect(tokenStorage.refreshToken, isNull);
  });

  test('login throws when access token is empty', () async {
    dio.interceptors.clear();

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'accessToken': '', 'refreshToken': 'test-refresh-token'},
            ),
          );
        },
      ),
    );

    await expectLater(
      authService.login(username: 'test-user', password: 'test-password'),
      throwsA(isA<FormatException>()),
    );

    expect(tokenStorage.accessToken, isNull);
    expect(tokenStorage.refreshToken, isNull);
  });
}
