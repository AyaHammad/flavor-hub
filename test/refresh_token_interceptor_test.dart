import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/interceptors/auth_interceptor.dart';
import 'package:flavor_hub/interceptors/refresh_token_interceptor.dart';
import 'package:flavor_hub/services/auth_token_store.dart';

class FakeAuthTokenStorage implements AuthTokenStorage {
  String? accessToken = 'old-access-token';
  String? refreshToken = 'old-refresh-token';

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

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handle);

  final FutureOr<ResponseBody> Function(RequestOptions options) handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return await handle(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, Map<String, dynamic> data) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  test('refreshes tokens and retries request after 401', () async {
    final storage = FakeAuthTokenStorage();
    var refreshCalls = 0;
    var protectedCalls = 0;

    final refreshDio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    refreshDio.httpClientAdapter = FakeAdapter((options) {
      refreshCalls++;
      return jsonResponse(200, {
        'accessToken': 'new-access-token',
        'refreshToken': 'new-refresh-token',
      });
    });

    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    dio.httpClientAdapter = FakeAdapter((options) {
      protectedCalls++;

      if (options.headers['Authorization'] == 'Bearer new-access-token') {
        return jsonResponse(200, {'success': true});
      }

      return jsonResponse(401, {'message': 'Unauthorized'});
    });

    dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

    dio.interceptors.add(
      RefreshTokenInterceptor(
        dio: dio,
        tokenStorage: storage,
        refreshDio: refreshDio,
      ),
    );

    try {
      final response = await dio.get('protected');

      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(protectedCalls, 2);
      expect(storage.accessToken, 'new-access-token');
      expect(storage.refreshToken, 'new-refresh-token');
    } finally {
      dio.close();
      refreshDio.close();
    }
  });
  test('clears tokens when refresh fails', () async {
    final storage = FakeAuthTokenStorage();
    var refreshCalls = 0;

    final refreshDio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    refreshDio.httpClientAdapter = FakeAdapter((options) {
      refreshCalls++;
      return jsonResponse(401, {'message': 'Invalid refresh token'});
    });

    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    dio.httpClientAdapter = FakeAdapter((options) {
      return jsonResponse(401, {'message': 'Unauthorized'});
    });

    dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

    dio.interceptors.add(
      RefreshTokenInterceptor(
        dio: dio,
        tokenStorage: storage,
        refreshDio: refreshDio,
      ),
    );

    try {
      await expectLater(dio.get('protected'), throwsA(isA<DioException>()));

      expect(refreshCalls, 1);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    } finally {
      dio.close();
      refreshDio.close();
    }
  });
  test('uses one refresh for concurrent requests', () async {
    final storage = FakeAuthTokenStorage();

    var refreshCalls = 0;
    var protectedCalls = 0;

    final releaseRefresh = Completer<void>();
    final allInitialRequestsReceived = Completer<void>();

    final refreshDio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    refreshDio.httpClientAdapter = FakeAdapter((options) async {
      refreshCalls++;

      // Keep refresh pending until all three requests receive 401.
      await releaseRefresh.future;

      return jsonResponse(200, {
        'accessToken': 'new-access-token',
        'refreshToken': 'new-refresh-token',
      });
    });

    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://test.example/',
        validateStatus: (status) => status != null && status < 400,
      ),
    );

    dio.httpClientAdapter = FakeAdapter((options) {
      protectedCalls++;

      if (options.headers['Authorization'] == 'Bearer new-access-token') {
        return jsonResponse(200, {'success': true});
      }

      if (protectedCalls == 3 && !allInitialRequestsReceived.isCompleted) {
        allInitialRequestsReceived.complete();
      }

      return jsonResponse(401, {'message': 'Unauthorized'});
    });

    dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

    dio.interceptors.add(
      RefreshTokenInterceptor(
        dio: dio,
        tokenStorage: storage,
        refreshDio: refreshDio,
      ),
    );

    try {
      final requests = Future.wait([
        dio.get('protected/1'),
        dio.get('protected/2'),
        dio.get('protected/3'),
      ]);

      await allInitialRequestsReceived.future;

      // Allow the shared refresh request to finish.
      releaseRefresh.complete();

      final responses = await requests;

      expect(responses.length, 3);
      expect(responses.every((response) => response.statusCode == 200), isTrue);
      expect(refreshCalls, 1);
      expect(protectedCalls, 6);
      expect(storage.accessToken, 'new-access-token');
      expect(storage.refreshToken, 'new-refresh-token');
    } finally {
      if (!releaseRefresh.isCompleted) {
        releaseRefresh.complete();
      }

      dio.close();
      refreshDio.close();
    }
  });
}
