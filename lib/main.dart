import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'storage/meal_summary_adapter.dart';
import 'models/meal_summary.dart';

import 'interceptors/auth_interceptor.dart';
import 'interceptors/refresh_token_interceptor.dart';
import 'interceptors/api_key_interceptor.dart';

import 'router/app_router.dart';

import 'services/api_client.dart';
import 'services/meal_repository.dart';
import 'services/token_store.dart';

import 'services/auth_api_client.dart';
import 'services/auth_service.dart';
import 'services/auth_token_store.dart';

import 'services/pagination_api_client.dart';
import 'services/pagination_repository.dart';
import 'data/pagination_remote_data_source.dart';

import 'services/cursor_api_client.dart';
import 'data/cursor_remote_data_source.dart';
import 'services/cursor_repository.dart';

import 'state/browse_state.dart';
import 'state/discover_state.dart';
import 'state/pagination_state.dart';
import 'state/cursor_pagination_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  Hive.registerAdapter(MealSummaryAdapter());

  await Hive.openBox<MealSummary>('meals_cache');
  await Hive.openBox<dynamic>('meal_search_cache');
  await Hive.openBox<String>('meal_details_cache');

  // TheMealDB API client and repository.
  final tokenStore = TokenStore(defaultApiKey: ApiKeyInterceptor.defaultApiKey);

  await tokenStore.init();

  final apiClient = ApiClient(tokenStore: tokenStore);

  final repository = MealRepository(
    apiClient: apiClient,
    mealCache: Hive.box<MealSummary>('meals_cache'),
    searchCache: Hive.box<dynamic>('meal_search_cache'),
    detailCache: Hive.box<String>('meal_details_cache'),
  );

  // Offset Pagination services.
  final paginationApiClient = PaginationApiClient();

  final paginationDataSource = PaginationRemoteDataSource(
    dio: paginationApiClient.dio,
  );

  final paginationRepository = PaginationRepository(
    remoteDataSource: paginationDataSource,
  );

  // Cursor Pagination services.
  final cursorApiClient = CursorApiClient();

  final cursorDataSource = CursorRemoteDataSource(dio: cursorApiClient.dio);

  final cursorRepository = CursorRepository(remoteDataSource: cursorDataSource);

  // Secure storage for JWT tokens.
  final authTokenStore = AuthTokenStore();

  // Separate Dio client for authentication.
  final authApiClient = AuthApiClient();

  authApiClient.dio.interceptors.add(
    AuthInterceptor(tokenStorage: authTokenStore),
  );

  authApiClient.dio.interceptors.add(
    RefreshTokenInterceptor(
      dio: authApiClient.dio,
      tokenStorage: authTokenStore,
    ),
  );

  final authService = AuthService(
    apiClient: authApiClient,
    tokenStore: authTokenStore,
  );

  runApp(
    FlavorHubApp(
      tokenStore: tokenStore,
      apiClient: apiClient,
      repository: repository,
      authTokenStore: authTokenStore,
      authApiClient: authApiClient,
      authService: authService,
      paginationApiClient: paginationApiClient,
      paginationRepository: paginationRepository,
      cursorApiClient: cursorApiClient,
      cursorRepository: cursorRepository,
    ),
  );
}

class FlavorHubApp extends StatelessWidget {
  const FlavorHubApp({
    super.key,
    required this.tokenStore,
    required this.apiClient,
    required this.repository,
    required this.authTokenStore,
    required this.authApiClient,
    required this.authService,
    required this.paginationApiClient,
    required this.paginationRepository,
    required this.cursorApiClient,
    required this.cursorRepository,
  });

  final TokenStore tokenStore;
  final ApiClient apiClient;
  final MealRepository repository;

  final AuthTokenStorage authTokenStore;
  final AuthApiClient authApiClient;
  final AuthService authService;

  final PaginationApiClient paginationApiClient;
  final PaginationRepository paginationRepository;

  // Cursor Pagination dependencies.
  final CursorApiClient cursorApiClient;
  final CursorRepository cursorRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Existing TheMealDB services.
        ChangeNotifierProvider<TokenStore>.value(value: tokenStore),
        Provider<ApiClient>.value(value: apiClient),
        Provider<MealRepository>.value(value: repository),
        ChangeNotifierProvider<DiscoverState>(
          create: (_) => DiscoverState(repository: repository),
        ),
        ChangeNotifierProvider<BrowseState>(
          create: (_) => BrowseState(repository: repository),
        ),

        // Existing authentication services.
        Provider<AuthTokenStorage>.value(value: authTokenStore),
        Provider<AuthApiClient>.value(value: authApiClient),
        Provider<AuthService>.value(value: authService),

        // Offset Pagination services.
        Provider<PaginationApiClient>.value(value: paginationApiClient),
        Provider<PaginationRepository>.value(value: paginationRepository),
        ChangeNotifierProvider<PaginationState>(
          create: (_) => PaginationState(repository: paginationRepository),
        ),

        // Cursor Pagination services.
        Provider<CursorApiClient>.value(value: cursorApiClient),
        Provider<CursorRepository>.value(value: cursorRepository),
        ChangeNotifierProvider<CursorPaginationState>(
          create: (_) => CursorPaginationState(repository: cursorRepository),
        ),
      ],
      child: MaterialApp.router(
        title: 'Flavor Hub',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE87532)),
          scaffoldBackgroundColor: const Color(0xFFFFFBF7),
          appBarTheme: const AppBarTheme(centerTitle: false),
          cardTheme: CardThemeData(
            elevation: 1,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        routerConfig: AppRouter.router,
      ),
    );
  }
}
