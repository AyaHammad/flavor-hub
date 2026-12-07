import 'package:dio/dio.dart';
import 'package:flavor_hub/extensions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/failure.dart';
import '../models/meal.dart';
import '../services/meal_repository.dart';

class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({super.key, required this.mealId});

  final int mealId;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  Meal? _meal;
  AppFailure? _failure;

  CancelToken? _cancelToken;
  bool _isLoading = true;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadMeal();
      }
    });
  }

  Future<void> _loadMeal() async {
    _cancelToken?.cancel('A new detail request has started.');

    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _isLoading = true;
      _failure = null;
    });

    try {
      final repository = context.read<MealRepository>();

      final meal = await repository.mealById(widget.mealId, cancelToken: token);

      if (!_isCurrent(token)) return;

      setState(() {
        _meal = meal;
        _failure = null;
        _isLoading = false;
      });
    } on AppFailure catch (error) {
      if (!_isCurrent(token) || error is RequestCancelled) {
        return;
      }

      setState(() {
        _failure = error;
        _isLoading = false;
      });
    } catch (_) {
      if (!_isCurrent(token)) return;

      setState(() {
        _failure = const UnknownFailure(false);
        _isLoading = false;
      });
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }
    }
  }

  bool _isCurrent(CancelToken token) {
    return mounted &&
        !_disposed &&
        !token.isCancelled &&
        identical(_cancelToken, token);
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelToken?.cancel('Meal detail screen closed.');
    _cancelToken = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_meal?.name ?? 'Recipe Details')),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_failure != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56),
              const SizedBox(height: 12),
              Text(_failure!.userMessage, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadMeal,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final meal = _meal;

    if (meal == null) {
      return const Center(child: Text('Recipe details are unavailable.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: meal.thumb.isEmpty
                ? const Center(child: Icon(Icons.restaurant, size: 64))
                : Image.network(
                    meal.thumb,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.broken_image_outlined, size: 64),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (meal.category.isNotEmpty)
                      Chip(
                        avatar: const Icon(Icons.restaurant_menu),
                        label: Text(meal.category),
                      ),
                    if (meal.area.isNotEmpty)
                      Chip(
                        avatar: const Icon(Icons.public),
                        label: Text(meal.area),
                      ),
                    ...meal.tags.map((tag) => Chip(label: Text(tag))),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Ingredients', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                if (meal.ingredients.isEmpty)
                  const Text('No ingredients listed.')
                else
                  ...meal.ingredients.map(
                    (ingredient) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ingredient.measure.isEmpty
                                  ? ingredient.name
                                  : '${ingredient.name} — '
                                        '${ingredient.measure}',
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                Text('Instructions', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                if (meal.instructions.isEmpty)
                  const Text('No instructions available.')
                else
                  ..._instructionSteps(meal.instructions).map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(step, style: theme.textTheme.bodyLarge),
                    ),
                  ),
                if (meal.validYoutubeUrl case final url?) ...[
                  const SizedBox(height: 16),
                  Text('Video', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  SelectableText(url),
                ],

                if (meal.validSourceUrl case final url?) ...[
                  const SizedBox(height: 16),
                  Text('Recipe Source', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  SelectableText(url),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _instructionSteps(String instructions) {
    return instructions
        .split(RegExp(r'\n+'))
        .map((step) => step.trim())
        .where((step) => step.isNotEmpty)
        .toList(growable: false);
  }
}
