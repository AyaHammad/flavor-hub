import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:flavor_hub/data/local_meal_data_source.dart';
import 'package:flavor_hub/models/meal_summary.dart';
import 'package:flavor_hub/storage/meal_summary_adapter.dart';

void main() {
  late Directory tempDir;
  late Box<MealSummary> mealCache;
  late Box<dynamic> searchCache;
  late Box<String> detailCache;
  late LocalMealDataSource localDataSource;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('flavor_hub_test_');

    Hive.init(tempDir.path);
    Hive.registerAdapter(MealSummaryAdapter());

    mealCache = await Hive.openBox<MealSummary>('meals');
    searchCache = await Hive.openBox<dynamic>('searches');
    detailCache = await Hive.openBox<String>('details');

    localDataSource = LocalMealDataSource(
      mealCache: mealCache,
      searchCache: searchCache,
      detailCache: detailCache,
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('saves meals and retrieves them from cache', () async {
    const meal = MealSummary(
      id: '52772',
      name: 'Teriyaki Chicken',
      category: 'Chicken',
      area: 'Japanese',
      thumb: 'https://example.com/meal.jpg',
    );

    await localDataSource.saveMeals('Chicken', [meal]);

    final cachedMeals = localDataSource.getMeals('chicken');

    expect(cachedMeals, isNotNull);
    expect(cachedMeals, hasLength(1));
    expect(cachedMeals!.first.id, '52772');
    expect(cachedMeals.first.name, 'Teriyaki Chicken');
  });

  test('returns null when search is not cached', () {
    expect(localDataSource.getMeals('unknown meal'), isNull);
  });
}
