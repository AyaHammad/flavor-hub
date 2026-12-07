import 'package:dio/dio.dart';

class PaginationRemoteDataSource {
  PaginationRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<RecipePage> fetchRecipes({
    required int limit,
    required int skip,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      'recipes',
      queryParameters: {'limit': limit, 'skip': skip},
      cancelToken: cancelToken,
    );

    final data = response.data;

    if (data is! Map || data['recipes'] is! List) {
      throw const FormatException('Invalid recipes response.');
    }

    final recipes = (data['recipes'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final total = data['total'];
    final skipValue = data['skip'];

    if (total is! num || skipValue is! num) {
      throw const FormatException('Missing pagination metadata.');
    }

    return RecipePage(
      recipes: recipes,
      total: total.toInt(),
      skip: skipValue.toInt(),
    );
  }
}

class RecipePage {
  const RecipePage({
    required this.recipes,
    required this.total,
    required this.skip,
  });

  final List<Map<String, dynamic>> recipes;
  final int total;
  final int skip;

  bool get hasMore => skip + recipes.length < total;
}
