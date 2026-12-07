import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';

import '../core/failure.dart';
import '../data/local_meal_data_source.dart';
import '../data/remote_meal_data_source.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/meal_summary.dart';
import 'api_client.dart';

class MealRepository {
  MealRepository({
    required ApiClient apiClient,
    Box<MealSummary>? mealCache,
    Box<dynamic>? searchCache,
    Box<String>? detailCache,
    LocalMealDataSource? localDataSource,
    RemoteMealDataSource? remoteDataSource,
  }) : _remoteDataSource =
           remoteDataSource ?? RemoteMealDataSource(dio: apiClient.dio),
       _localDataSource =
           localDataSource ??
           (mealCache != null && searchCache != null && detailCache != null
               ? LocalMealDataSource(
                   mealCache: mealCache,
                   searchCache: searchCache,
                   detailCache: detailCache,
                 )
               : null);

  final RemoteMealDataSource _remoteDataSource;
  final LocalMealDataSource? _localDataSource;

  Future<List<MealSummary>> searchMeals(
    String query, {
    CancelToken? cancelToken,
  }) async {
    final searchQuery = query.trim();

    if (searchQuery.isEmpty) return [];

    try {
      final meals = await _remoteDataSource.searchMeals(
        searchQuery,
        cancelToken: cancelToken,
      );

      await _localDataSource?.saveMeals(searchQuery, meals);

      return meals;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      final cachedMeals = _localDataSource?.getMeals(searchQuery);

      if (cachedMeals != null) {
        return cachedMeals;
      }

      throw AppFailure.from(error, requestLabel: 'Search meals');
    }
  }

  Stream<List<MealSummary>> watchSearchMeals(
    String query, {
    CancelToken? cancelToken,
  }) async* {
    final searchQuery = query.trim();

    if (searchQuery.isEmpty) {
      yield <MealSummary>[];
      return;
    }

    final cachedMeals = _localDataSource?.getMeals(searchQuery);

    if (cachedMeals != null) {
      yield cachedMeals;
    }

    try {
      final freshMeals = await _remoteDataSource.searchMeals(
        searchQuery,
        cancelToken: cancelToken,
      );

      await _localDataSource?.saveMeals(searchQuery, freshMeals);

      yield freshMeals;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      if (cachedMeals == null) {
        throw AppFailure.from(error, requestLabel: 'Search meals');
      }
    }
  }

  Future<List<MealSummary>> mealsByCategory(
    String category, {
    CancelToken? cancelToken,
  }) async {
    try {
      return await _remoteDataSource.mealsByCategory(
        category,
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      throw AppFailure.from(error, requestLabel: 'Meals by category');
    }
  }

  Future<List<MealSummary>> mealsByArea(
    String area, {
    CancelToken? cancelToken,
  }) async {
    try {
      return await _remoteDataSource.mealsByArea(
        area,
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      throw AppFailure.from(error, requestLabel: 'Meals by area');
    }
  }

  Future<List<MealCategory>> categories({CancelToken? cancelToken}) async {
    try {
      return await _remoteDataSource.categories(cancelToken: cancelToken);
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      throw AppFailure.from(error, requestLabel: 'Load categories');
    }
  }

  Future<List<String>> areas({CancelToken? cancelToken}) async {
    try {
      return await _remoteDataSource.areas(cancelToken: cancelToken);
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      throw AppFailure.from(error, requestLabel: 'Load areas');
    }
  }

  Future<Meal> mealById(int id, {CancelToken? cancelToken}) async {
    try {
      final mealJson = await _remoteDataSource.mealJsonById(
        id,
        cancelToken: cancelToken,
      );

      final meal = Meal.fromJson(mealJson);

      await _localDataSource?.saveMealDetails(id.toString(), mealJson);

      return meal;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      final cachedMeal = _localDataSource?.getMealDetails(id.toString());

      if (cachedMeal != null) {
        return cachedMeal;
      }

      throw AppFailure.from(error, requestLabel: 'Load meal details');
    }
  }

  Future<Meal> randomMeal({CancelToken? cancelToken}) async {
    try {
      return await _remoteDataSource.randomMeal(cancelToken: cancelToken);
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;

      throw AppFailure.from(error, requestLabel: 'Load random meal');
    }
  }
}
