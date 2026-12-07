import 'package:flutter/foundation.dart';

import '../services/cursor_repository.dart';

class CursorPaginationState extends ChangeNotifier {
  CursorPaginationState({
    required CursorRepository repository,
    this.pageSize = 10,
  }) : _repository = repository;

  final CursorRepository _repository;
  final int pageSize;

  final List<Map<String, dynamic>> _countries = [];

  List<Map<String, dynamic>> get countries => List.unmodifiable(_countries);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasNextPage = true;
  bool get hasNextPage => _hasNextPage;

  String? _nextCursor;
  String? get nextCursor => _nextCursor;

  String? _error;
  String? get error => _error;

  bool _disposed = false;

  Future<void> loadNextPage() async {
    if (_isLoading || !_hasNextPage || _disposed) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final page = await _repository.fetchCountries(
        first: pageSize,
        after: _nextCursor,
      );

      if (_disposed) return;

      _countries.addAll(page.countries);
      _nextCursor = page.nextCursor;
      _hasNextPage = page.hasNextPage;
    } catch (error, stackTrace) {
      debugPrint('Countries API error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (_disposed) return;
      _error = error.toString();
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (_isLoading || _disposed) return;

    _countries.clear();
    _nextCursor = null;
    _hasNextPage = true;
    _error = null;

    await loadNextPage();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
