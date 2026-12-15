import 'package:flutter_test/flutter_test.dart';
import 'package:loka/core/config/env_config.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/utils/geo_utils.dart';
import 'package:loka/features/explore/data/mock_cafe_repository.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';

void main() {
  group('MockCafeRepository & WfcFilter (Kota Semarang)', () {
    final repo = MockCafeRepository();

    test('returns all 10 seeded Semarang spots with valid distances', () async {
      final cafes = await repo.fetchNearbyCafes(
        userLatitude: EnvConfig.defaultLatitude,
        userLongitude: EnvConfig.defaultLongitude,
        filter: const WfcFilter(),
      );

      expect(cafes.length, 10);
      expect(cafes.every((c) => c.city == 'Semarang'), isTrue);
      // Sorted nearest first by default
      for (var i = 1; i < cafes.length; i++) {
        expect(
          cafes[i].distanceMeters,
          greaterThanOrEqualTo(cafes[i - 1].distanceMeters),
        );
      }
    });

    test('filters strictly by Musholla availability', () async {
      final cafes = await repo.fetchNearbyCafes(
        userLatitude: EnvConfig.defaultLatitude,
        userLongitude: EnvConfig.defaultLongitude,
        filter: const WfcFilter(onlyWithMusholla: true),
      );

      expect(cafes.length, 9);
      expect(cafes.every((c) => c.hasMusholla), isTrue);
      expect(
        cafes.any((c) => c.slug == 'sudut-simpang-semarang'),
        isFalse,
      );
    });

    test('combines Wi-Fi speed, abundant outlets, quiet noise, and late night', () async {
      const filter = WfcFilter(
        minWifiMbps: 80,
        outletLevels: {OutletAvailability.abundant},
        noiseLevels: {NoiseLevel.quiet},
        onlyLateNight: true,
        onlyWithMusholla: true,
        sortBy: CafeSortOption.fastestWifi,
      );

      final cafes = await repo.fetchNearbyCafes(
        userLatitude: EnvConfig.defaultLatitude,
        userLongitude: EnvConfig.defaultLongitude,
        filter: filter,
      );

      expect(cafes, isNotEmpty);
      expect(cafes.first.slug, 'kala-ruang-tembalang');
      for (final cafe in cafes) {
        expect(cafe.avgWifiDownMbps, greaterThanOrEqualTo(80));
        expect(cafe.outletAvailability, OutletAvailability.abundant);
        expect(cafe.noiseLevel, NoiseLevel.quiet);
        expect(cafe.hasMusholla, isTrue);
        expect(cafe.isLateNight || cafe.is24Hours, isTrue);
      }
    });

    test('filters by budget menu price and district search query', () async {
      const filter = WfcFilter(
        searchQuery: 'tembalang',
        maxMinPriceIdr: 20000,
      );

      final cafes = await repo.fetchNearbyCafes(
        userLatitude: EnvConfig.defaultLatitude,
        userLongitude: EnvConfig.defaultLongitude,
        filter: filter,
      );

      expect(cafes.length, 1);
      expect(cafes.single.name, 'Kala Ruang Kopi & Kerja');
    });
  });

  group('Formatters & Geo utilities', () {
    test('handles overnight operating hours accurately', () {
      expect(
        isCafeOpenAt(
          openTime: '07:00',
          closeTime: '01:00',
          is24Hours: false,
          at: DateTime(2026, 12, 4, 0, 30),
        ),
        isTrue,
      );
      expect(
        isCafeOpenAt(
          openTime: '07:00',
          closeTime: '01:00',
          is24Hours: false,
          at: DateTime(2026, 12, 4, 3, 0),
        ),
        isFalse,
      );
      expect(
        isCafeOpenAt(
          openTime: '00:00',
          closeTime: '23:59',
          is24Hours: true,
          at: DateTime(2026, 12, 4, 3, 30),
        ),
        isTrue,
      );
    });

    test('computes realistic Haversine distance from Simpang Lima to Tembalang', () {
      final meters = calculateDistanceMeters(
        lat1: -6.9932,
        lng1: 110.4203,
        lat2: -7.0532,
        lng2: 110.4368,
      );
      expect(meters, greaterThan(6000));
      expect(meters, lessThan(8000));
    });
  });
}
