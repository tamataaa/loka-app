import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:loka/features/routing/data/route_service.dart';

void main() {
  test('OsrmRouteService parses GeoJSON polyline and Indonesian steps', () async {
    final mockClient = MockClient((request) async {
      expect(request.url.host, 'router.project-osrm.org');
      expect(request.url.path, contains('/route/v1/driving/'));
      return http.Response(
        jsonEncode({
          'code': 'Ok',
          'routes': [
            {
              'distance': 4200.5,
              'duration': 780.0,
              'geometry': {
                'type': 'LineString',
                'coordinates': [
                  [110.4203, -6.9932],
                  [110.4250, -7.0100],
                  [110.4368, -7.0532],
                ],
              },
              'legs': [
                {
                  'steps': [
                    {
                      'distance': 1200.0,
                      'duration': 240.0,
                      'name': 'Jl. Pandanaran',
                      'maneuver': {
                        'type': 'depart',
                        'modifier': 'straight',
                        'location': [110.4203, -6.9932],
                      },
                    },
                    {
                      'distance': 3000.5,
                      'duration': 540.0,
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
                  ],
                },
              ],
            },
          ],
        }),
        200,
      );
    });

    final service = OsrmRouteService(client: mockClient);
    final result = await service.fetchRoute(
      origin: const LatLng(-6.9932, 110.4203),
      destination: const LatLng(-7.0532, 110.4368),
      mode: TravelMode.driving,
    );

    expect(result.isFallbackDirectLine, isFalse);
    expect(result.points.length, 3);
    expect(result.points.first.latitude, closeTo(-6.9932, 0.0001));
    expect(result.points.last.longitude, closeTo(110.4368, 0.0001));
    expect(result.distanceMeters, closeTo(4200.5, 0.1));
    expect(result.durationSeconds, closeTo(780.0, 0.1));
    expect(result.steps.length, 3);
    expect(result.steps[0].instruction, 'Mulai perjalanan melalui Jl. Pandanaran');
    expect(result.steps[1].instruction, 'Belok kiri ke Jl. Prof. Soedarto');
    expect(result.steps[2].instruction, 'Tiba di tujuan');
  });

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
