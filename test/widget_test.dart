import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flavor_hub/interceptors/auth_interceptor.dart';
import 'package:flavor_hub/interceptors/refresh_token_interceptor.dart';
import 'package:flavor_hub/interceptors/api_key_interceptor.dart';

import 'package:flavor_hub/services/auth_api_client.dart';
import 'package:flavor_hub/services/auth_service.dart';
import 'package:flavor_hub/services/auth_token_store.dart';
import 'package:flavor_hub/services/api_client.dart';
import 'package:flavor_hub/services/meal_repository.dart';
import 'package:flavor_hub/services/token_store.dart';

import 'package:flavor_hub/services/pagination_api_client.dart';
import 'package:flavor_hub/data/pagination_remote_data_source.dart';
import 'package:flavor_hub/services/pagination_repository.dart';

import 'package:flavor_hub/services/cursor_api_client.dart';
import 'package:flavor_hub/data/cursor_remote_data_source.dart';
import 'package:flavor_hub/services/cursor_repository.dart';

import 'package:flavor_hub/main.dart';
import 'package:flavor_hub/screens/discover_screen.dart';

class FakeAuthTokenStore implements AuthTokenStorage {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('FlavorHubApp displays the Discover screen', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final tokenStore = TokenStore(
      defaultApiKey: ApiKeyInterceptor.defaultApiKey,
    );

    await tokenStore.init();

    final apiClient = ApiClient(tokenStore: tokenStore);
    final repository = MealRepository(apiClient: apiClient);

    // Offset Pagination services.
    final paginationApiClient = PaginationApiClient();

    final paginationDataSource = PaginationRemoteDataSource(
      dio: paginationApiClient.dio,
    );

    final paginationRepository = PaginationRepository(
      remoteDataSource: paginationDataSource,
    );

    // Cursor Pagination services.
    final cursorApiClient = CursorApiClient();

    final cursorDataSource = CursorRemoteDataSource(dio: cursorApiClient.dio);

    final cursorRepository = CursorRepository(
      remoteDataSource: cursorDataSource,
    );

    // Authentication services.
    final authTokenStore = FakeAuthTokenStore();

    await authTokenStore.saveTokens(
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
    );

    final authApiClient = AuthApiClient();

    authApiClient.dio.interceptors.add(
      AuthInterceptor(tokenStorage: authTokenStore),
    );

    authApiClient.dio.interceptors.add(
      RefreshTokenInterceptor(
        dio: authApiClient.dio,
        tokenStorage: authTokenStore,
      ),
    );

    final authService = AuthService(
      apiClient: authApiClient,
      tokenStore: authTokenStore,
    );

    await tester.pumpWidget(
      FlavorHubApp(
        tokenStore: tokenStore,
        apiClient: apiClient,
        repository: repository,
        authTokenStore: authTokenStore,
        authApiClient: authApiClient,
        authService: authService,
        paginationApiClient: paginationApiClient,
        paginationRepository: paginationRepository,
        cursorApiClient: cursorApiClient,
        cursorRepository: cursorRepository,
      ),
    );

    await tester.pump();

    expect(find.byType(DiscoverScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());

    apiClient.dio.close(force: true);
    paginationApiClient.dio.close(force: true);
    cursorApiClient.dio.close(force: true);
    authApiClient.dio.close(force: true);

    tokenStore.dispose();
    await authTokenStore.clearTokens();
  });
}
