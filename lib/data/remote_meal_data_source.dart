import 'package:dio/dio.dart';
import '../core/failure.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/meal_summary.dart';

class RemoteMealDataSource {
  RemoteMealDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<List<MealSummary>> searchMeals(
    String query, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      'search.php',
      queryParameters: {'s': query},
      cancelToken: cancelToken,
    );

    return _parseMeals(response.data);
  }

  Future<List<MealSummary>> mealsByCategory(
    String category, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      'filter.php',
      queryParameters: {'c': category},
      cancelToken: cancelToken,
    );

    return _parseMeals(response.data);
  }

  Future<List<MealSummary>> mealsByArea(
    String area, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      'filter.php',
      queryParameters: {'a': area},
      cancelToken: cancelToken,
    );

    return _parseMeals(response.data);
  }

  Future<List<MealCategory>> categories({CancelToken? cancelToken}) async {
    final response = await _dio.get<dynamic>(
      'categories.php',
      cancelToken: cancelToken,
    );

    final data = response.data;

    if (data is! Map || data['categories'] is! List) {
      return <MealCategory>[];
    }

    return (data['categories'] as List)
        .whereType<Map>()
        .map(
          (item) => MealCategory(
            id: item['idCategory']?.toString() ?? '',
            name: item['strCategory']?.toString() ?? '',
            thumb: item['strCategoryThumb']?.toString() ?? '',
            description: item['strCategoryDescription']?.toString() ?? '',
          ),
        )
        .toList();
  }

  Future<List<String>> areas({CancelToken? cancelToken}) async {
    final response = await _dio.get<dynamic>(
      'list.php',
      queryParameters: {'a': 'list'},
      cancelToken: cancelToken,
    );

    final data = response.data;

    if (data is! Map || data['meals'] is! List) {
      return <String>[];
    }

    return (data['meals'] as List)
        .whereType<Map>()
        .map((item) => item['strArea'])
        .whereType<String>()
        .toList();
  }

  Future<Map<String, dynamic>> mealJsonById(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      'lookup.php',
      queryParameters: {'i': id},
      cancelToken: cancelToken,
    );

    final meals = _mealObjects(response.data);

    if (meals.isEmpty) {
      throw const NotFound();
    }

    return meals.first;
  }

  Future<Meal> mealById(int id, {CancelToken? cancelToken}) async {
    final json = await mealJsonById(id, cancelToken: cancelToken);

    return Meal.fromJson(json);
  }

  Future<Meal> randomMeal({CancelToken? cancelToken}) async {
    final response = await _dio.get<dynamic>(
      'random.php',
      cancelToken: cancelToken,
    );

    final meals = _mealObjects(response.data);

    if (meals.isEmpty) {
      throw const NotFound();
    }

    return Meal.fromJson(meals.first);
  }

  List<MealSummary> _parseMeals(dynamic payload) {
    return _mealObjects(payload)
        .map(
          (json) => MealSummary(
            id: _stringValue(json['idMeal']),
            name: _stringValue(json['strMeal']),
            category: _stringValue(json['strCategory']),
            area: _stringValue(json['strArea']),
            thumb: _stringValue(json['strMealThumb']),
          ),
        )
        .toList();
  }

  List<Map<String, dynamic>> _mealObjects(dynamic payload) {
    if (payload is! Map || payload['meals'] is! List) {
      return <Map<String, dynamic>>[];
    }

    return (payload['meals'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _stringValue(dynamic value) => value?.toString() ?? '';
}
