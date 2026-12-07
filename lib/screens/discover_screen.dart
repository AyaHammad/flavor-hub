import 'dart:async';

import 'package:flavor_hub/extensions.dart';
import 'package:flavor_hub/widgets/app_bottom_navigation.dart';
import 'package:flavor_hub/widgets/empty_view.dart';
import 'package:flavor_hub/widgets/error_view.dart';
import 'package:flavor_hub/widgets/loading_view.dart';
import 'package:flavor_hub/widgets/meal_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/discover_state.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;

  void _onSearchChanged(String value) {
    _debounce?.cancel();

    if (value.isBlank) {
      context.read<DiscoverState>().search('');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      context.read<DiscoverState>().search(value);
    });
  }

  Future<void> _surpriseMe() async {
    final discoverState = context.read<DiscoverState>();
    final meal = await discoverState.surpriseMe();

    if (!mounted || meal == null) return;

    final id = int.tryParse(meal.id);

    if (id == null) return;

    context.push('/meal/$id');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoverState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Discover Recipes')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'What would you like to cook?',
                    style: context.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search recipes...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                _debounce?.cancel();
                                context.read<DiscoverState>().search('');
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _surpriseMe,
                      icon: const Icon(Icons.casino_outlined),
                      label: const Text('Surprise me'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildContent(context, state)),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }

  Widget _buildContent(BuildContext context, DiscoverState state) {
    switch (state.status) {
      case MealStatus.idle:
        return const EmptyView(
          title: 'Discover recipes',
          message: 'Search for a recipe to get started.',
          icon: Icons.restaurant_menu,
        );

      case MealStatus.loading:
        return const LoadingView(message: 'Loading recipes...');

      case MealStatus.empty:
        return const EmptyView(
          title: 'No recipes found',
          message: 'Try another search or change your filters.',
        );

      case MealStatus.error:
        return ErrorView(
          message: state.failure?.userMessage ?? 'Something went wrong.',
          onRetry: state.retry,
        );

      case MealStatus.ready:
        if (state.meals.isEmpty) {
          return const EmptyView();
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.76,
          ),
          itemCount: state.meals.length,
          itemBuilder: (context, index) {
            final meal = state.meals[index];

            return MealCard(
              meal: meal,
              onTap: () {
                final id = int.tryParse(meal.id);

                if (id != null) {
                  context.push('/meal/$id');
                }
              },
            );
          },
        );
    }
  }
}
