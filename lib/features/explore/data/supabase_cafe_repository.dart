import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/explore/domain/cafe_repository.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';

/// Production repository backed by Supabase PostgreSQL + PostGIS RPC
/// `get_nearby_wfc_cafes`.
class SupabaseCafeRepository implements CafeRepository {
  SupabaseCafeRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CafeSpot>> fetchNearbyCafes({
    required double userLatitude,
    required double userLongitude,
    required WfcFilter filter,
    double radiusMeters = 20000,
  }) async {
    final response = await _client.rpc(
      'get_nearby_wfc_cafes',
      params: {
        'user_lat': userLatitude,
        'user_lng': userLongitude,
        'radius_meters': radiusMeters,
        'min_wifi_mbps': filter.minWifiMbps,
        'outlet_levels': filter.outletLevels.isEmpty
            ? null
            : filter.outletLevels.map((e) => e.dbValue).toList(),
        'noise_levels': filter.noiseLevels.isEmpty
            ? null
            : filter.noiseLevels.map((e) => e.dbValue).toList(),
        'max_min_price_idr': filter.maxMinPriceIdr,
        'only_late_night': filter.onlyLateNight,
        'only_with_musholla': filter.onlyWithMusholla,
        'only_with_meeting_room': filter.onlyWithMeetingRoom,
        'only_indoor_ac': filter.onlyIndoorAc,
        'search_query': filter.searchQuery.trim().isEmpty
            ? null
            : filter.searchQuery.trim(),
      },
    );

    final rows = (response as List).whereType<Map<String, dynamic>>();
    final cafes = rows.map(CafeSpot.fromJson).toList();
    return filter.sortCafes(cafes);
  }

  @override
  Future<CafeSpot?> fetchCafeById(
    String id, {
    required double userLatitude,
    required double userLongitude,
  }) async {
    final cafes = await fetchNearbyCafes(
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      filter: const WfcFilter(),
      radiusMeters: 100000,
    );
    for (final cafe in cafes) {
      if (cafe.id == id) return cafe;
    }
    return null;
  }
}
