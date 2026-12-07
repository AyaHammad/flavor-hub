import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/browse_state.dart';
import '../state/discover_state.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BrowseState>().load();
    });
  }

  Future<void> _selectCategory(String category) async {
    await context.read<DiscoverState>().selectCategory(category);

    if (!mounted) return;
    context.go('/');
  }

  Future<void> _selectArea(String area) async {
    await context.read<DiscoverState>().selectArea(area);

    if (!mounted) return;
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BrowseState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Browse Recipes')),
      body: _buildBody(context, state),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }

  Widget _buildBody(BuildContext context, BrowseState state) {
    if (state.isLoading && state.categories.isEmpty && state.areas.isEmpty) {
      return const LoadingView(message: 'Loading categories and areas...');
    }

    if (state.failure != null &&
        state.categories.isEmpty &&
        state.areas.isEmpty) {
      return ErrorView(
        message: state.failure!.userMessage,
        onRetry: () => state.load(),
      );
    }

    if (state.categories.isEmpty && state.areas.isEmpty) {
      return const EmptyView(
        title: 'Nothing to browse',
        message: 'No categories or areas are available right now.',
        icon: Icons.restaurant_menu,
      );
    }

    return RefreshIndicator(
      onRefresh: state.load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Categories', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),

          if (state.categories.isEmpty)
            const EmptyView(
              title: 'No categories found',
              message: 'Try refreshing the page.',
              icon: Icons.category_outlined,
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final category = state.categories[index];

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _selectCategory(category.name),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: category.thumb.isEmpty
                              ? const Center(
                                  child: Icon(Icons.restaurant, size: 40),
                                )
                              : Image.network(
                                  category.thumb,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Center(
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        size: 40,
                                      ),
                                    );
                                  },
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 28),

          Text('Areas', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),

          if (state.areas.isEmpty)
            const EmptyView(
              title: 'No areas found',
              message: 'Try refreshing the page.',
              icon: Icons.public,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.areas.map((area) {
                return ActionChip(
                  avatar: const Icon(Icons.public, size: 18),
                  label: Text(area),
                  onPressed: () => _selectArea(area),
                );
              }).toList(),
            ),

          if (state.isLoading) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],

          if (state.failure != null) ...[
            const SizedBox(height: 16),
            ErrorView(
              message: state.failure!.userMessage,
              onRetry: () => state.load(),
            ),
          ],
        ],
      ),
    );
  }
}
