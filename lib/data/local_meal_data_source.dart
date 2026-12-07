import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../models/meal.dart';
import '../models/meal_summary.dart';

class LocalMealDataSource {
  LocalMealDataSource({
    required Box<MealSummary> mealCache,
    required Box<dynamic> searchCache,
    required Box<String> detailCache,
  }) : _mealCache = mealCache,
       _searchCache = searchCache,
       _detailCache = detailCache;

  final Box<MealSummary> _mealCache;
  final Box<dynamic> _searchCache;
  final Box<String> _detailCache;

  Future<void> saveMeals(String query, List<MealSummary> meals) async {
    final ids = <String>[];

    for (final meal in meals) {
      if (meal.id.isEmpty) continue;

      await _mealCache.put(meal.id, meal);
      ids.add(meal.id);
    }

    await _searchCache.put(query.trim().toLowerCase(), ids);
  }

  List<MealSummary>? getMeals(String query) {
    final key = query.trim().toLowerCase();

    if (!_searchCache.containsKey(key)) return null;

    final cachedIds = _searchCache.get(key);
    if (cachedIds is! List) return null;

    final meals = <MealSummary>[];

    for (final id in cachedIds) {
      if (id is! String) continue;

      final meal = _mealCache.get(id);
      if (meal != null) meals.add(meal);
    }

    return meals;
  }

  Future<void> saveMealDetails(String id, Map<String, dynamic> json) async {
    await _detailCache.put(id, jsonEncode(json));
  }

  Meal? getMealDetails(String id) {
    final cachedJson = _detailCache.get(id);

    if (cachedJson == null) return null;

    final decoded = jsonDecode(cachedJson);
    if (decoded is! Map<String, dynamic>) return null;

    return Meal.fromJson(decoded);
  }
}
