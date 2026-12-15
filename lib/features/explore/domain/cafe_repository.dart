import 'cafe_spot.dart';
import 'wfc_filter.dart';

abstract interface class CafeRepository {
  Future<List<CafeSpot>> fetchNearbyCafes({
    required double userLatitude,
    required double userLongitude,
    required WfcFilter filter,
    double radiusMeters = 20000,
  });

  Future<CafeSpot?> fetchCafeById(
    String id, {
    required double userLatitude,
    required double userLongitude,
  });
}
