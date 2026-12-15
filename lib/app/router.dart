import 'package:go_router/go_router.dart';

import 'package:loka/app/shell_screen.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/collections/presentation/screens/collections_screen.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/screens/explore_screen.dart';

GoRouter createLokaRouter({bool enableNetworkTiles = true}) {
  return GoRouter(
    initialLocation: '/explore',
    routes: [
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
                path: '/collections',
                builder: (context, state) => const CollectionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/contribute',
                builder: (context, state) => const ContributeScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/cafe/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final extra = state.extra;
          return CafeDetailScreen(
            cafeId: id,
            initialCafe: extra is CafeSpot ? extra : null,
          );
        },
      ),
    ],
  );
}
