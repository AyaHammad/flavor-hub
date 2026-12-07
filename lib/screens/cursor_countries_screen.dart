import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/cursor_pagination_state.dart';
import '../widgets/app_bottom_navigation.dart';

class CursorCountriesScreen extends StatefulWidget {
  const CursorCountriesScreen({super.key});

  @override
  State<CursorCountriesScreen> createState() => _CursorCountriesScreenState();
}

class _CursorCountriesScreenState extends State<CursorCountriesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CursorPaginationState>().loadNextPage();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 300) {
      context.read<CursorPaginationState>().loadNextPage();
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
    final state = context.watch<CursorPaginationState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cursor Pagination'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : state.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(state),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }

  Widget _buildBody(CursorPaginationState state) {
    if (state.countries.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.countries.isEmpty && state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: state.loadNextPage,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (state.countries.isEmpty) {
      return const Center(child: Text('No countries found.'));
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount:
          state.countries.length +
          (state.isLoading || state.error != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= state.countries.length) {
          if (state.error != null) {
            return Center(
              child: TextButton(
                onPressed: state.loadNextPage,
                child: const Text('Retry loading more'),
              ),
            );
          }

          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final country = state.countries[index];

        return Card(
          child: ListTile(
            leading: Text(
              country['emoji']?.toString() ?? '🌍',
              style: const TextStyle(fontSize: 28),
            ),
            title: Text(country['name']?.toString() ?? 'Unknown country'),
            subtitle: Text('Code: ${country['code'] ?? 'N/A'}'),
          ),
        );
      },
    );
  }
}
