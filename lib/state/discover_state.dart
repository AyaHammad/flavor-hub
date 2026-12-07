import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/failure.dart';
import '../models/meal.dart';
import '../models/meal_summary.dart';
import '../services/meal_repository.dart';

enum MealStatus { idle, loading, ready, empty, error }

class DiscoverState extends ChangeNotifier {
  DiscoverState({required MealRepository repository})
    : _repository = repository;

  final MealRepository _repository;

  MealStatus _status = MealStatus.idle;
  List<MealSummary> _meals = [];
  AppFailure? _failure;

  String _query = '';
  String? _selectedCategory;
  String? _selectedArea;

  CancelToken? _cancelToken;
  bool _disposed = false;

  Future<void> Function()? _lastOperation;

  MealStatus get status => _status;

  List<MealSummary> get meals => List.unmodifiable(_meals);

  AppFailure? get failure => _failure;

  String get query => _query;

  String? get selectedCategory => _selectedCategory;

  String? get selectedArea => _selectedArea;

  bool get hasFilters => _selectedCategory != null || _selectedArea != null;

  Future<void> search(String query) async {
    final value = query.trim();

    if (value.isEmpty) {
      _cancelCurrentRequest();

      _query = '';
      _selectedCategory = null;
      _selectedArea = null;
      _lastOperation = null;
      _meals = [];
      _failure = null;
      _status = MealStatus.idle;

      _notifyIfActive();
      return;
    }

    _query = value;
    _selectedCategory = null;
    _selectedArea = null;

    _lastOperation = () => search(value);

    await _loadSearchMeals(value);
  }

  Future<void> selectCategory(String category) async {
    _query = '';
    _selectedCategory = category;
    _selectedArea = null;

    _lastOperation = () => selectCategory(category);

    await _loadMeals(
      (token) => _repository.mealsByCategory(category, cancelToken: token),
    );
  }

  Future<void> selectArea(String area) async {
    _query = '';
    _selectedCategory = null;
    _selectedArea = area;

    _lastOperation = () => selectArea(area);

    await _loadMeals(
      (token) => _repository.mealsByArea(area, cancelToken: token),
    );
  }

  Future<void> clearFilters() async {
    _cancelCurrentRequest();

    _query = '';
    _selectedCategory = null;
    _selectedArea = null;
    _lastOperation = null;
    _meals = [];
    _failure = null;
    _status = MealStatus.idle;

    _notifyIfActive();
  }

  Future<void> retry() async {
    final operation = _lastOperation;

    if (operation != null) {
      await operation();
    }
  }

  Future<Meal?> surpriseMe() async {
    _cancelCurrentRequest();

    final token = CancelToken();
    _cancelToken = token;

    _status = MealStatus.loading;
    _failure = null;
    _notifyIfActive();

    try {
      final meal = await _repository.randomMeal(cancelToken: token);

      if (!_isCurrent(token)) return null;

      return meal;
    } on AppFailure catch (error) {
      if (!_isCurrent(token) || error is RequestCancelled) {
        return null;
      }

      _failure = error;
      _status = MealStatus.error;
      _notifyIfActive();

      return null;
    } catch (_) {
      if (!_isCurrent(token)) return null;

      _failure = const UnknownFailure(false);
      _status = MealStatus.error;
      _notifyIfActive();

      return null;
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;

        if (_status == MealStatus.loading) {
          _status = _meals.isEmpty ? MealStatus.idle : MealStatus.ready;
        }

        _notifyIfActive();
      }
    }
  }

  Future<void> _loadSearchMeals(String query) async {
    _cancelCurrentRequest();

    final token = CancelToken();
    _cancelToken = token;

    _failure = null;
    _status = MealStatus.loading;
    _notifyIfActive();

    try {
      await for (final results in _repository.watchSearchMeals(
        query,
        cancelToken: token,
      )) {
        if (!_isCurrent(token)) return;

        _meals = results;
        _failure = null;
        _status = results.isEmpty ? MealStatus.empty : MealStatus.ready;

        _notifyIfActive();
      }
    } on AppFailure catch (error) {
      if (!_isCurrent(token) || error is RequestCancelled) {
        return;
      }

      _failure = error;
      _status = MealStatus.error;
    } catch (_) {
      if (!_isCurrent(token)) return;

      _failure = const UnknownFailure(false);
      _status = MealStatus.error;
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
        _notifyIfActive();
      }
    }
  }

  Future<void> _loadMeals(
    Future<List<MealSummary>> Function(CancelToken token) request,
  ) async {
    _cancelCurrentRequest();

    final token = CancelToken();
    _cancelToken = token;

    _failure = null;
    _status = MealStatus.loading;
    _notifyIfActive();

    try {
      final results = await request(token);

      if (!_isCurrent(token)) return;

      _meals = results;
      _failure = null;
      _status = results.isEmpty ? MealStatus.empty : MealStatus.ready;
    } on AppFailure catch (error) {
      if (!_isCurrent(token) || error is RequestCancelled) {
        return;
      }

      _failure = error;
      _status = MealStatus.error;
    } catch (_) {
      if (!_isCurrent(token)) return;

      _failure = const UnknownFailure(false);
      _status = MealStatus.error;
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }

      _notifyIfActive();
    }
  }

  bool _isCurrent(CancelToken token) {
    return !_disposed && !token.isCancelled && identical(_cancelToken, token);
  }

  void _cancelCurrentRequest() {
    _cancelToken?.cancel('A newer request has started.');
    _cancelToken = null;
  }

  void _notifyIfActive() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelCurrentRequest();
    _lastOperation = null;
    super.dispose();
  }
}
