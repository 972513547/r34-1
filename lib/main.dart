import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'presentation/common/age_gate_page.dart';
import 'presentation/common/shell_page.dart';
import 'presentation/favorites/favorites_page.dart';
import 'presentation/home/home_page.dart';
import 'presentation/history/history_page.dart';
import 'presentation/player/play_route_page.dart';
import 'presentation/player/video_detail_page.dart';
import 'presentation/profile/profile_page.dart';
import 'presentation/search/search_page.dart';
import 'presentation/settings/settings_page.dart';
import 'providers/video_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const R34App(),
    ),
  );
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final ageConfirmed = ref.watch(ageConfirmedProvider);
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      final goingAge = state.matchedLocation == '/age';
      if (!ageConfirmed && !goingAge) return '/age';
      if (ageConfirmed && goingAge) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/age',
        builder: (context, state) => const AgeGatePage(),
      ),
      GoRoute(
        path: '/video/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => VideoDetailPage(
          pageUrl: state.uri.queryParameters['u'] ?? '',
        ),
      ),
      GoRoute(
        path: '/play/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => PlayRoutePage(
          pageUrl: state.uri.queryParameters['u'] ?? '',
        ),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/history',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HistoryPage(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => ShellPage(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomePage()),
          GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
          GoRoute(
            path: '/favorites',
            builder: (context, state) => const FavoritesPage(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfilePage(),
          ),
        ],
      ),
    ],
  );
});

class R34App extends ConsumerWidget {
  const R34App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'R34 Client',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
    );
  }
}