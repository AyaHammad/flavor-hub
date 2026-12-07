import 'package:flutter/foundation.dart';

import '../services/pagination_repository.dart';
import '../data/pagination_remote_data_source.dart';

class PaginationState extends ChangeNotifier {
  PaginationState({
    required PaginationRepository repository,
    this.pageSize = 10,
  }) : _repository = repository;

  final PaginationRepository _repository;
  final int pageSize;

  final List<Map<String, dynamic>> _recipes = [];

  List<Map<String, dynamic>> get recipes => List.unmodifiable(_recipes);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasMore = true;
  bool get hasMore => _hasMore;

  String? _error;
  String? get error => _error;

  int _skip = 0;
  bool _disposed = false;

  Future<void> loadNextPage() async {
    if (_isLoading || !_hasMore || _disposed) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final RecipePage page = await _repository.fetchRecipes(
        limit: pageSize,
        skip: _skip,
      );

      if (_disposed) return;

      _recipes.addAll(page.recipes);
      _skip = page.skip + page.recipes.length;
      _hasMore = page.hasMore;
    } catch (_) {
      if (_disposed) return;

      _error = 'Could not load recipes. Please try again.';
    } finally {
      _isLoading = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  Future<void> refresh() async {
    if (_isLoading || _disposed) return;

    _recipes.clear();
    _skip = 0;
    _hasMore = true;
    _error = null;

    notifyListeners();

    await loadNextPage();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
