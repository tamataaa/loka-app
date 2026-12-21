import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:loka/features/routing/data/route_service.dart';

Map<String, dynamic> _routeObject({
  required double distance,
  required double duration,
  int extraIntermediateSteps = 0,
}) {
  final steps = <Map<String, dynamic>>[
    {
      'distance': 1200.0,
      'duration': duration * 0.2,
      'name': 'Jl. Pandanaran',
      'maneuver': {
        'type': 'depart',
        'modifier': 'straight',
        'location': [110.4203, -6.9932],
      },
    },
    for (var i = 0; i < extraIntermediateSteps; i++)
      {
        'distance': 400.0,
        'duration': 20.0,
        'name': 'Jl. Barito',
        'maneuver': {
          'type': 'turn',
          'modifier': 'right',
          'location': [110.4230, -7.0050],
        },
      },
    {
      'distance': distance - 1200.0,
      'duration': duration * 0.8,
      'name': 'Jl. Prof. Soedarto',
      'maneuver': {
        'type': 'turn',
        'modifier': 'left',
        'location': [110.4250, -7.0100],
      },
    },
    {
      'distance': 0.0,
      'duration': 0.0,
      'name': '',
      'maneuver': {
        'type': 'arrive',
        'location': [110.4368, -7.0532],
      },
    },
  ];

  return {
    'distance': distance,
    'duration': duration,
    'geometry': {
      'type': 'LineString',
      'coordinates': [
        [110.4203, -6.9932],
        [110.4250, -7.0100],
        [110.4368, -7.0532],
      ],
    },
    'legs': [
      {'steps': steps},
    ],
  };
}

String _sampleOsrmRoutes(List<Map<String, dynamic>> routes) {
  return jsonEncode({'code': 'Ok', 'routes': routes});
}

void main() {
  test(
    'OsrmRouteService calibrates optimistic driving ETA to realistic urban duration',
    () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'routing.openstreetmap.de');
        expect(request.url.path, contains('/routed-car/route/v1/driving/'));
        expect(request.url.queryParameters['alternatives'], 'true');
        // Optimistic OSRM: 11.5 km in 600s (10 min), 16 total steps.
        return http.Response(
          _sampleOsrmRoutes([
            _routeObject(
              distance: 11500.0,
              duration: 600.0,
              extraIntermediateSteps: 13,
            ),
          ]),
          200,
        );
      });

      final service = OsrmRouteService(client: mockClient);
      final driveResult = await service.fetchRoute(
        origin: const LatLng(-6.9522, 110.4602),
        destination: const LatLng(-7.0168, 110.4150),
        mode: TravelMode.driving,
      );

      expect(driveResult.isFallbackDirectLine, isFalse);
      expect(driveResult.distanceMeters, closeTo(11500.0, 0.1));
      // Should be calibrated to ~19 minutes (1139s), close to Google Maps (19 mnt).
      expect(driveResult.durationSeconds, greaterThanOrEqualTo(1080));
      expect(driveResult.durationSeconds, lessThanOrEqualTo(1260));
      expect(formatRouteDuration(driveResult.durationSeconds), '~19 mnt');
    },
  );

  test(
    'OsrmRouteService picks shorter non-toll route when routed-foot detours excessively',
    () async {
      final requestedPaths = <String>[];
      final mockClient = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path.contains('/routed-foot/')) {
          // Foot returns 2 alternatives, shortest is still a huge 15.8 km detour.
          return http.Response(
            _sampleOsrmRoutes([
              _routeObject(distance: 16500.0, duration: 12000.0),
              _routeObject(distance: 15800.0, duration: 11500.0),
            ]),
            200,
          );
        }
        if (request.url.path.contains('/routed-bike/')) {
          // Non-toll city streets route is only 11.0 km.
          return http.Response(
            _sampleOsrmRoutes([
              _routeObject(distance: 11800.0, duration: 2800.0),
              _routeObject(distance: 11000.0, duration: 2600.0),
            ]),
            200,
          );
        }
        return http.Response('error', 503);
      });

      final service = OsrmRouteService(client: mockClient);
      final walkResult = await service.fetchRoute(
        origin: const LatLng(-6.9522, 110.4602),
        destination: const LatLng(-7.0168, 110.4150),
        mode: TravelMode.walking,
      );

      expect(requestedPaths.any((p) => p.contains('/routed-foot/')), isTrue);
      expect(requestedPaths.any((p) => p.contains('/routed-bike/')), isTrue);
      expect(walkResult.distanceMeters, closeTo(11000.0, 0.1));
      // 11000 / 1.28 ≈ 8594 s ≈ 2 jam 24 mnt (matching Google Maps).
      expect(formatRouteDuration(walkResult.durationSeconds), '2 jam 24 mnt');
    },
  );

  test(
    'OsrmRouteService corrects unrealistic car-speed ETA returned by fallback server for walking',
    () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'routing.openstreetmap.de') {
          return http.Response('unavailable', 503);
        }
        return http.Response(
          _sampleOsrmRoutes([
            _routeObject(distance: 8300.0, duration: 480.0),
          ]),
          200,
        );
      });

      final service = OsrmRouteService(client: mockClient);
      final walkResult = await service.fetchRoute(
        origin: const LatLng(-6.9932, 110.4203),
        destination: const LatLng(-7.0532, 110.4368),
        mode: TravelMode.walking,
      );

      expect(walkResult.isFallbackDirectLine, isFalse);
      expect(walkResult.distanceMeters, closeTo(8300.0, 0.1));
      // 8300 / 1.28 ≈ 6484 s (~1 jam 49 mnt)
      expect(walkResult.durationSeconds, greaterThan(6300));
    },
  );

  test('OsrmRouteService falls back to direct line on network failure', () async {
    final mockClient = MockClient((_) async => http.Response('error', 503));
    final service = OsrmRouteService(client: mockClient);

    final result = await service.fetchRoute(
      origin: const LatLng(-6.9932, 110.4203),
      destination: const LatLng(-7.0532, 110.4368),
      mode: TravelMode.walking,
    );

    expect(result.isFallbackDirectLine, isTrue);
    expect(result.points.length, 2);
    expect(result.distanceMeters, greaterThan(6000));
    expect(result.mode, TravelMode.walking);
    expect(result.steps.length, 2);
  });

  test('formatRouteDuration formats minutes and hours cleanly', () {
    expect(formatRouteDuration(240), '~4 mnt');
    expect(formatRouteDuration(3600), '1 jam');
    expect(formatRouteDuration(4500), '1 jam 15 mnt');
  });
}
