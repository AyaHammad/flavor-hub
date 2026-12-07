import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/pagination_state.dart';
import '../widgets/app_bottom_navigation.dart';

class PaginatedRecipesScreen extends StatefulWidget {
  const PaginatedRecipesScreen({super.key});

  @override
  State<PaginatedRecipesScreen> createState() => _PaginatedRecipesScreenState();
}

class _PaginatedRecipesScreenState extends State<PaginatedRecipesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<PaginationState>().loadNextPage();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 300) {
      context.read<PaginationState>().loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PaginationState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paginated Recipes'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : () => state.refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(state),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }

  Widget _buildBody(PaginationState state) {
    if (state.recipes.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.recipes.isEmpty && state.error != null) {
      return _buildError(state);
    }

    if (state.recipes.isEmpty) {
      return const Center(child: Text('No recipes found.'));
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount:
          state.recipes.length +
          (state.isLoading || state.error != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= state.recipes.length) {
          if (state.error != null) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: TextButton.icon(
                  onPressed: state.loadNextPage,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry loading more'),
                ),
              ),
            );
          }

          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final recipe = state.recipes[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: recipe['image'] is String
                ? Image.network(
                    recipe['image'] as String,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.restaurant),
                  )
                : const Icon(Icons.restaurant),
            title: Text(recipe['name']?.toString() ?? 'Unnamed recipe'),
            subtitle: Text('Rating: ${recipe['rating'] ?? 'N/A'}'),
          ),
        );
      },
    );
  }

  Widget _buildError(PaginationState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state.error ?? 'Could not load recipes.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: state.loadNextPage,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
