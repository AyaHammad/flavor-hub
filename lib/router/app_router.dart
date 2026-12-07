import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../services/auth_token_store.dart';
import '../screens/browse_screen.dart';
import '../screens/discover_screen.dart';
import '../screens/error_screen.dart';
import '../screens/meal_detail_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/login_screen.dart';
import '../screens/paginated_recipes_screen.dart';
import '../screens/cursor_countries_screen.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) async {
      final accessToken = await context
          .read<AuthTokenStorage>()
          .getAccessToken();

      final isLoggedIn = accessToken != null && accessToken.trim().isNotEmpty;
      final isLoginPage = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoginPage) {
        return '/login';
      }

      if (isLoggedIn && isLoginPage) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'discover',
        builder: (context, state) => const DiscoverScreen(),
      ),
      GoRoute(
        path: '/browse',
        name: 'browse',
        builder: (context, state) => const BrowseScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/paginated-recipes',
        name: 'paginated-recipes',
        builder: (context, state) => const PaginatedRecipesScreen(),
      ),
      GoRoute(
        path: '/cursor-countries',
        name: 'cursor-countries',
        builder: (context, state) => const CursorCountriesScreen(),
      ),
      GoRoute(
        path: '/meal/:id',
        name: 'meal-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');

          if (id == null || id <= 0) {
            return const ErrorScreen(message: 'Invalid recipe ID.');
          }

          return MealDetailScreen(mealId: id);
        },
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    ],
    errorBuilder: (context, state) {
      return const ErrorScreen();
    },
  );
}
