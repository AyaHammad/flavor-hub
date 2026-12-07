import 'dart:convert';
import 'dart:io';
import 'helpers/fake_http_client_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flavor_hub/models/meal_summary.dart';
import 'package:flavor_hub/storage/meal_summary_adapter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/core/failure.dart';
import 'package:flavor_hub/services/api_client.dart';
import 'package:flavor_hub/services/meal_repository.dart';
import 'package:flavor_hub/services/token_store.dart';
import 'package:hive_ce/hive.dart';

ResponseBody jsonResponse(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late TokenStore tokenStore;
  late ApiClient apiClient;
  late MealRepository repository;
  late Dio dio;
  late Directory tempDir;
  late Box<MealSummary> mealCache;
  late Box<dynamic> searchCache;
  late Box<String> detailCache;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('flavor_hub_test_');

    Hive.init(tempDir.path);

    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(MealSummaryAdapter());
    }

    mealCache = await Hive.openBox<MealSummary>('meals_cache');
    searchCache = await Hive.openBox<dynamic>('meal_search_cache');
    detailCache = await Hive.openBox<String>('meal_details_cache');

    tokenStore = TokenStore(defaultApiKey: '1');
    apiClient = ApiClient(tokenStore: tokenStore);

    repository = MealRepository(
      apiClient: apiClient,
      mealCache: mealCache,
      searchCache: searchCache,
      detailCache: detailCache,
    );

    dio = apiClient.dio;
  });

  tearDown(() async {
    dio.close(force: true);
    tokenStore.dispose();

    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('searchMeals parses meal summaries', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken Casserole',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
            'strMealThumb': 'https://example.test/meal.jpg',
          },
        ],
      });
    });

    final meals = await repository.searchMeals('chicken');

    expect(meals, hasLength(1));
    expect(meals.first.id, '52772');
    expect(meals.first.name, 'Teriyaki Chicken Casserole');
    expect(meals.first.category, 'Chicken');
    expect(meals.first.area, 'Japanese');
  });

  test('searchMeals returns an empty list when meals is null', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'meals': null});
    });

    final meals = await repository.searchMeals('no-match');

    expect(meals, isEmpty);
  });

  test('mealById parses a meal detail', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken',
            'strMealThumb': 'https://example.test/meal.jpg',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
            'strInstructions': 'Cook the chicken and serve.',
            'strIngredient1': 'Chicken',
            'strMeasure1': '500 g',
            'strIngredient2': 'Soy sauce',
            'strMeasure2': '2 tbsp',
            'strIngredient3': '',
            'strMeasure3': '',
            'strTags': 'Dinner, Easy',
            'strYoutube': 'https://youtube.com/watch?v=example',
            'strSource': 'https://example.test/recipe',
          },
        ],
      });
    });

    final meal = await repository.mealById(52772);

    expect(meal, isNotNull);
    expect(meal.id, '52772');
    expect(meal.name, 'Teriyaki Chicken');
    expect(meal.ingredients, hasLength(2));
    expect(meal.ingredients.first.name, 'Chicken');
    expect(meal.ingredients.first.measure, '500 g');
    expect(meal.tags, contains('Dinner'));
    expect(meal.youtubeUrl, contains('youtube.com'));
  });

  test('mealById returns cached details when the network fails', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken',
            'strMealThumb': 'https://example.test/meal.jpg',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
            'strInstructions': 'Cook the chicken and serve.',
            'strIngredient1': 'Chicken',
            'strMeasure1': '500 g',
            'strIngredient2': 'Soy sauce',
            'strMeasure2': '2 tbsp',
            'strTags': 'Dinner, Easy',
            'strYoutube': 'https://youtube.com/watch?v=example',
            'strSource': 'https://example.test/recipe',
          },
        ],
      });
    });

    final firstMeal = await repository.mealById(52772);

    expect(firstMeal.name, 'Teriyaki Chicken');
    expect(detailCache.containsKey('52772'), isTrue);

    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'No internet connection',
      );
    });

    final cachedMeal = await repository.mealById(52772);

    expect(cachedMeal.id, '52772');
    expect(cachedMeal.name, 'Teriyaki Chicken');
    expect(cachedMeal.ingredients, hasLength(2));
    expect(cachedMeal.ingredients.first.name, 'Chicken');
  });

  test('mealById throws NotFound when no meal is found', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'meals': null});
    });

    await expectLater(repository.mealById(999999), throwsA(isA<NotFound>()));
  });

  test('searchMeals returns cached results when the network fails', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
            'strMealThumb': 'https://example.test/meal.jpg',
          },
        ],
      });
    });

    final firstResult = await repository.searchMeals('chicken');

    expect(firstResult, hasLength(1));
    expect(mealCache.get('52772')?.name, 'Teriyaki Chicken');
    expect(searchCache.containsKey('chicken'), isTrue);

    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'No internet connection',
      );
    });

    final cachedResult = await repository.searchMeals('chicken');

    expect(cachedResult, hasLength(1));
    expect(cachedResult.first.id, '52772');
    expect(cachedResult.first.name, 'Teriyaki Chicken');
  });

  test(
    'watchSearchMeals emits cached results before fresh network results',
    () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'meals': [
            {
              'idMeal': '10001',
              'strMeal': 'Cached Chicken',
              'strCategory': 'Chicken',
              'strArea': 'Japanese',
              'strMealThumb': 'https://example.test/cached.jpg',
            },
          ],
        });
      });

      await repository.searchMeals('chicken');

      // Then simulate newer results from the network.
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'meals': [
            {
              'idMeal': '10002',
              'strMeal': 'Fresh Chicken',
              'strCategory': 'Chicken',
              'strArea': 'Japanese',
              'strMealThumb': 'https://example.test/fresh.jpg',
            },
          ],
        });
      });

      final emissions = <List<MealSummary>>[];

      await for (final meals in repository.watchSearchMeals('chicken')) {
        emissions.add(meals);
      }

      expect(emissions, hasLength(2));

      expect(emissions[0].first.name, 'Cached Chicken');

      expect(emissions[1].first.name, 'Fresh Chicken');

      expect(mealCache.get('10002')?.name, 'Fresh Chicken');
    },
  );

  test('maps HTTP 500 to ServerFailure', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'message': 'Server error'}, statusCode: 500);
    });

    await expectLater(
      repository.searchMeals('chicken'),
      throwsA(isA<ServerFailure>()),
    );
  });
}
