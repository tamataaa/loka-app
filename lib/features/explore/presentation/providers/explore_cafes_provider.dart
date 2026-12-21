import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'cafe_repository_provider.dart';
import 'location_provider.dart';
import 'wfc_filter_provider.dart';

enum ExploreViewMode { map, list }

final exploreViewModeProvider = StateProvider<ExploreViewMode>(
  (ref) => ExploreViewMode.map,
);

final selectedCafeIdProvider = StateProvider<String?>((ref) => null);

final exploreCafesProvider = FutureProvider<List<CafeSpot>>((ref) async {
  final repository = ref.watch(cafeRepositoryProvider);
  final anchor = ref.watch(cafeQueryAnchorProvider);
  final filter = ref.watch(wfcFilterProvider);

  return repository.fetchNearbyCafes(
    userLatitude: anchor.latitude,
    userLongitude: anchor.longitude,
    filter: filter,
  );
});

final cafeByIdProvider = FutureProvider.family<CafeSpot?, String>((
  ref,
  cafeId,
) async {
  final repository = ref.watch(cafeRepositoryProvider);
  final anchor = ref.watch(cafeQueryAnchorProvider);

  return repository.fetchCafeById(
    cafeId,
    userLatitude: anchor.latitude,
    userLongitude: anchor.longitude,
  );
});
