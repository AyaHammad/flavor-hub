import 'dart:convert';
import 'helpers/fake_http_client_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/core/failure.dart';
import 'package:flavor_hub/interceptors/api_key_interceptor.dart';
import 'package:flavor_hub/services/api_client.dart';
import 'package:flavor_hub/services/meal_repository.dart';
import 'package:flavor_hub/services/token_store.dart';
import 'package:flavor_hub/state/discover_state.dart';


ResponseBody jsonResponse(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TokenStore tokenStore;
  late ApiClient apiClient;
  late MealRepository repository;
  late DiscoverState state;
  late Dio dio;

  setUp(() {
    tokenStore = TokenStore(defaultApiKey: ApiKeyInterceptor.defaultApiKey);
    apiClient = ApiClient(tokenStore: tokenStore);
    repository = MealRepository(apiClient: apiClient);
    state = DiscoverState(repository: repository);
    dio = apiClient.dio;
  });

  tearDown(() {
    state.dispose();
    dio.close(force: true);
    tokenStore.dispose();
  });

  test('initial state is idle with no meals', () {
    expect(state.status, MealStatus.idle);
    expect(state.meals, isEmpty);
    expect(state.failure, isNull);
    expect(state.query, isEmpty);
  });

  test('search returns meals and sets ready status', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken Casserole',
            'strMealThumb': 'https://example.com/meal.jpg',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
          },
        ],
      });
    });

    await state.search('chicken');

    expect(state.status, MealStatus.ready);
    expect(state.meals, hasLength(1));
    expect(state.meals.first.id, '52772');
    expect(state.meals.first.name, 'Teriyaki Chicken Casserole');
    expect(state.query, 'chicken');
    expect(state.failure, isNull);
  });

  test('search with no results sets empty status', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'meals': null});
    });

    await state.search('no matching meal');

    expect(state.status, MealStatus.empty);
    expect(state.meals, isEmpty);
    expect(state.failure, isNull);
  });

  test('search with blank query resets to idle', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'meals': []});
    });

    await state.search('chicken');
    await state.search('   ');

    expect(state.status, MealStatus.idle);
    expect(state.meals, isEmpty);
    expect(state.query, isEmpty);
    expect(state.failure, isNull);
  });

  test('search failure sets error status and failure', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({'message': 'Server error'}, statusCode: 500);
    });

    await state.search('chicken');

    expect(state.status, MealStatus.error);
    expect(state.failure, isA<ServerFailure>());
    expect(state.meals, isEmpty);
  });

  test('clearFilters resets search and selected filters', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken Casserole',
            'strMealThumb': 'https://example.com/meal.jpg',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
          },
        ],
      });
    });

    await state.search('chicken');
    await state.clearFilters();

    expect(state.status, MealStatus.idle);
    expect(state.meals, isEmpty);
    expect(state.query, isEmpty);
    expect(state.selectedCategory, isNull);
    expect(state.selectedArea, isNull);
    expect(state.hasFilters, isFalse);
  });

  test('retry repeats the last search', () async {
    var requestCount = 0;

    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      requestCount++;

      return jsonResponse({
        'meals': [
          {
            'idMeal': '52772',
            'strMeal': 'Teriyaki Chicken Casserole',
            'strMealThumb': 'https://example.com/meal.jpg',
            'strCategory': 'Chicken',
            'strArea': 'Japanese',
          },
        ],
      });
    });

    await state.search('chicken');
    await state.clearFilters();
    await state.search('chicken');

    expect(requestCount, 2);
    expect(state.status, MealStatus.ready);
    expect(state.meals, hasLength(1));
  });
}
