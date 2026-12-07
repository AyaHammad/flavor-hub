import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/failure.dart';
import '../models/meal_category.dart';
import '../services/meal_repository.dart';

class BrowseState extends ChangeNotifier {
  BrowseState({required MealRepository repository}) : _repository = repository;

  final MealRepository _repository;

  List<MealCategory> _categories = [];
  List<String> _areas = [];

  String? _selectedCategory;
  String? _selectedArea;

  bool _isLoading = false;
  AppFailure? _failure;

  CancelToken? _cancelToken;
  bool _disposed = false;

  List<MealCategory> get categories => List.unmodifiable(_categories);

  List<String> get areas => List.unmodifiable(_areas);

  String? get selectedCategory => _selectedCategory;
  String? get selectedArea => _selectedArea;

  bool get isLoading => _isLoading;
  AppFailure? get failure => _failure;

  bool get hasData => _categories.isNotEmpty || _areas.isNotEmpty;

  Future<void> load() async {
    _cancelCurrentRequest();

    final token = CancelToken();
    _cancelToken = token;

    _isLoading = true;
    _failure = null;
    _notifyIfActive();

    try {
      final categories = await _repository.categories(cancelToken: token);

      if (!_isCurrent(token)) return;

      _categories = categories;
      _notifyIfActive();

      final areas = await _repository.areas(cancelToken: token);

      if (!_isCurrent(token)) return;

      _areas = areas;
      _failure = null;
    } on AppFailure catch (error) {
      if (!_isCurrent(token) || error is RequestCancelled) {
        return;
      }

      _failure = error;
    } catch (_) {
      if (!_isCurrent(token)) return;

      _failure = const UnknownFailure(false);
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
        _isLoading = false;
      }

      _notifyIfActive();
    }
  }

  void selectCategory(String? category) {
    _selectedCategory = category;
    _selectedArea = null;
    _notifyIfActive();
  }

  void selectArea(String? area) {
    _selectedArea = area;
    _selectedCategory = null;
    _notifyIfActive();
  }

  void clearSelection() {
    _selectedCategory = null;
    _selectedArea = null;
    _notifyIfActive();
  }

  Future<void> retry() => load();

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
    super.dispose();
  }
}
