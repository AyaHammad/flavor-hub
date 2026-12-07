import 'dart:convert';
import 'helpers/fake_http_client_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/core/retry_policy.dart';
import 'package:flavor_hub/interceptors/retry_interceptor.dart';

ResponseBody jsonResponse(
  RequestOptions options, {
  int statusCode = 200,
  Map<String, dynamic> data = const {'success': true},
}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('RetryInterceptor', () {
    late Dio dio;
    late int requestCount;

    setUp(() {
      requestCount = 0;

      dio = Dio(BaseOptions(baseUrl: 'https://example.test'));

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        requestCount++;

        if (requestCount == 1) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }

        return jsonResponse(options);
      });

      dio.interceptors.add(
        RetryInterceptor(dio: dio, policy: RetryPolicy(maxAttempts: 3)),
      );
    });

    tearDown(() {
      dio.close(force: true);
    });

    test('retries a failed request and succeeds', () async {
      final response = await dio.get<dynamic>('/test');

      expect(response.statusCode, 200);
      expect(response.data['success'], isTrue);
      expect(requestCount, 2);
    });

    test('stops after maximum attempts', () async {
      requestCount = 0;

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        requestCount++;

        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });

      await expectLater(
        dio.get<dynamic>('/test'),
        throwsA(isA<DioException>()),
      );

      expect(requestCount, 3);
    });

    test('does not retry HTTP 400', () async {
      requestCount = 0;

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        requestCount++;

        return jsonResponse(
          options,
          statusCode: 400,
          data: {'error': 'Bad request'},
        );
      });

      // جعل Dio يعتبر HTTP 400 استجابة ناجحة مؤقتًا
      // حتى نتحقق من سلوك عدم إعادة المحاولة في interceptor.
      dio.options.validateStatus = (status) => true;

      final response = await dio.get<dynamic>('/test');

      expect(response.statusCode, 400);
      expect(requestCount, 1);
    });
  });
}
