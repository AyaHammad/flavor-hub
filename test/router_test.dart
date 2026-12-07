import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flavor_hub/screens/error_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoRouter router;

  setUp(() {
    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Text('Discover route')),
        ),
        GoRoute(
          path: '/browse',
          builder: (context, state) =>
              const Scaffold(body: Text('Browse route')),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) =>
              const Scaffold(body: Text('Settings route')),
        ),
        GoRoute(
          path: '/meal/:id',
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');

            if (id == null || id <= 0) {
              return const ErrorScreen(message: 'Invalid recipe ID.');
            }

            return Scaffold(body: Text('Meal ID: $id'));
          },
        ),
      ],
      errorBuilder: (context, state) {
        return const ErrorScreen();
      },
    );
  });

  tearDown(() {
    router.dispose();
  });

  testWidgets('opens Discover route', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    expect(find.text('Discover route'), findsOneWidget);
  });

  testWidgets('opens Browse route', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/browse');
    await tester.pumpAndSettle();

    expect(find.text('Browse route'), findsOneWidget);
  });

  testWidgets('opens Settings route', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/settings');
    await tester.pumpAndSettle();

    expect(find.text('Settings route'), findsOneWidget);
  });

  testWidgets('opens meal details with a valid ID', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/meal/52772');
    await tester.pumpAndSettle();

    expect(find.text('Meal ID: 52772'), findsOneWidget);
  });

  testWidgets('shows an error for an invalid meal ID', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/meal/abc');
    await tester.pumpAndSettle();

    expect(find.text('Invalid recipe ID.'), findsOneWidget);
  });

  testWidgets('shows an error for an unknown route', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/unknown-route');
    await tester.pumpAndSettle();

    expect(
      find.text('The page you requested could not be found.'),
      findsOneWidget,
    );
  });
}
