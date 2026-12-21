import 'package:go_router/go_router.dart';

import 'package:loka/app/shell_screen.dart';
import 'package:loka/features/auth/presentation/screens/auth_screen.dart';
import 'package:loka/features/auth/presentation/screens/profile_screen.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/collections/presentation/screens/collections_screen.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/contribute/presentation/screens/speedtest_screen.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/screens/explore_screen.dart';
import 'package:loka/features/splash/presentation/screens/splash_screen.dart';

GoRouter createLokaRouter({
  bool enableNetworkTiles = true,
  String initialLocation = '/splash',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      if (state.uri.host == 'login-callback' ||
          state.uri.path == '/login-callback') {
        return '/profile';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return LokaShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) =>
                    ExploreScreen(enableNetworkTiles: enableNetworkTiles),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/speedtest',
                builder: (context, state) => SpeedtestScreen(
                  initialCafeId: state.uri.queryParameters['cafeId'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collections',
                builder: (context, state) => const CollectionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/contribute',
                builder: (context, state) => ContributeScreen(
                  initialCafeId: state.uri.queryParameters['cafeId'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/cafe/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final extra = state.extra;
          return CafeDetailScreen(
            cafeId: id,
            initialCafe: extra is CafeSpot ? extra : null,
            enableNetworkTiles: enableNetworkTiles,
          );
        },
      ),
    ],
  );
}
