import 'auth_api_client.dart';
import 'auth_token_store.dart';

class AuthService {
  AuthService({
    required AuthApiClient apiClient,
    required AuthTokenStorage tokenStore,
  }) : _apiClient = apiClient,
       _tokenStore = tokenStore;

  final AuthApiClient _apiClient;
  final AuthTokenStorage _tokenStore;
  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      'auth/login',
      data: {'username': username, 'password': password},
    );

    final data = response.data;

    if (data == null ||
        data['accessToken'] is! String ||
        (data['accessToken'] as String).trim().isEmpty ||
        data['refreshToken'] is! String ||
        (data['refreshToken'] as String).trim().isEmpty) {
      throw const FormatException(
        'Invalid login response: tokens are missing or empty.',
      );
    }

    await _tokenStore.saveTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
  }

  Future<void> logout() {
    return _tokenStore.clearTokens();
  }
}
