import 'package:dio/dio.dart';

class CursorRemoteDataSource {
  CursorRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<CountryPage> fetchCountries({int first = 10, String? after}) async {
    final response = await _dio.get<dynamic>(
      'cursor',
      queryParameters: {
        'total': 137,
        'first': first,
        'sort': 'id',
        'datasetKey': 'flavor-hub',
        'after': ?after,
      },
    );

    final body = response.data;

    if (body is! Map || body['data'] is! Map) {
      throw const FormatException('Invalid pagination response.');
    }

    final data = body['data'] as Map;
    final items = data['items'];
    final pageInfo = data['pageInfo'];

    if (items is! List || pageInfo is! Map) {
      throw const FormatException('Missing pagination data.');
    }

    final hasNextPage = pageInfo['hasNextPage'];
    final endCursor = pageInfo['endCursor'];

    if (hasNextPage is! bool) {
      throw const FormatException('Invalid hasNextPage value.');
    }

    if (endCursor != null && endCursor is! String) {
      throw const FormatException('Invalid endCursor value.');
    }

    final records = <Map<String, dynamic>>[];

    for (final item in items) {
      if (item is Map) {
        records.add(Map<String, dynamic>.from(item));
      }
    }

    return CountryPage(
      countries: records,
      nextCursor: endCursor as String?,
      hasNextPage: hasNextPage,
    );
  }
}

class CountryPage {
  const CountryPage({
    required this.countries,
    required this.nextCursor,
    required this.hasNextPage,
  });

  final List<Map<String, dynamic>> countries;
  final String? nextCursor;
  final bool hasNextPage;
}
