import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/data/collections_repository.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';
import 'package:loka/features/explore/presentation/providers/cafe_repository_provider.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';

final collectionsRepositoryProvider = Provider<CollectionsRepository>((ref) {
  if (ref.watch(isSupabaseActiveProvider)) {
    return SupabaseCollectionsRepository(
      Supabase.instance.client,
      ref.watch(authRepositoryProvider),
    );
  }
  return MockCollectionsRepository();
});

final userCollectionsProvider = FutureProvider<List<SpotCollection>>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final repo = ref.watch(collectionsRepositoryProvider);
  return repo.fetchUserCollections(user.id);
});

final savedCafeIdsProvider = Provider<Set<String>>((ref) {
  final collections = ref.watch(userCollectionsProvider).valueOrNull ?? const [];
  final ids = <String>{};
  for (final col in collections) {
    ids.addAll(col.cafeIds);
  }
  return ids;
});

final allSemarangCafesProvider = FutureProvider<List<CafeSpot>>((ref) async {
  final repository = ref.watch(cafeRepositoryProvider);
  final anchor = ref.watch(cafeQueryAnchorProvider);
  return repository.fetchNearbyCafes(
    userLatitude: anchor.latitude,
    userLongitude: anchor.longitude,
    filter: const WfcFilter(),
    radiusMeters: 50000,
  );
});
