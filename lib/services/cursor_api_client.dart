import 'package:dio/dio.dart';

class CursorApiClient {
  late final Dio dio;

  CursorApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://randomapi.dev/api/pagination/',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );
  }
}
