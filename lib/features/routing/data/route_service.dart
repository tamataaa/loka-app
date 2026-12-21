import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'package:loka/core/utils/geo_utils.dart';

enum TravelMode {
  driving('driving', 'Motor / Mobil', Icons.directions_car_rounded),
  walking('foot', 'Jalan Kaki', Icons.directions_walk_rounded);

  const TravelMode(this.osrmProfile, this.label, this.icon);

  final String osrmProfile;
  final String label;
  final IconData icon;
}

@immutable
class RouteStep {
  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.maneuverType,
    this.maneuverModifier,
    required this.location,
  });

  final String instruction;
  final double distanceMeters;
  final double durationSeconds;
  final String maneuverType;
  final String? maneuverModifier;
  final LatLng location;
}

@immutable
class CafeRouteResult {
  const CafeRouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.steps,
    required this.mode,
    this.isFallbackDirectLine = false,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final List<RouteStep> steps;
  final TravelMode mode;
  final bool isFallbackDirectLine;
}

/// Fetches road-following routes and turn-by-turn steps directly inside Loka
/// using the public OSRM API, with a graceful straight-line fallback if offline.
class OsrmRouteService {
  OsrmRouteService({http.Client? client}) : _injectedClient = client;

  final http.Client? _injectedClient;

  Future<CafeRouteResult> fetchRoute({
    required LatLng origin,
    required LatLng destination,
    TravelMode mode = TravelMode.driving,
  }) async {
    final ownsClient = _injectedClient == null;
    final client = _injectedClient ?? http.Client();

    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/${mode.osrmProfile}/'
        '${origin.longitude},${origin.latitude};'
        '${destination.longitude},${destination.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );

      final response = await client
          .get(uri, headers: const {'User-Agent': 'id.loka.loka'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return _buildFallbackRoute(origin, destination, mode);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return _buildFallbackRoute(origin, destination, mode);
      }

      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty) {
        return _buildFallbackRoute(origin, destination, mode);
      }

      final route = routes.first;
      if (route is! Map<String, dynamic>) {
        return _buildFallbackRoute(origin, destination, mode);
      }

      final geometry = route['geometry'];
      final rawCoords = geometry is Map<String, dynamic>
          ? geometry['coordinates']
          : null;
      final points = <LatLng>[];
      if (rawCoords is List) {
        for (final coord in rawCoords) {
          if (coord is List && coord.length >= 2) {
            final lng = (coord[0] as num?)?.toDouble();
            final lat = (coord[1] as num?)?.toDouble();
            if (lat != null && lng != null) {
              points.add(LatLng(lat, lng));
            }
          }
        }
      }

      if (points.length < 2) {
        return _buildFallbackRoute(origin, destination, mode);
      }

      final distanceMeters =
          (route['distance'] as num?)?.toDouble() ??
          calculateDistanceMeters(
            lat1: origin.latitude,
            lng1: origin.longitude,
            lat2: destination.latitude,
            lng2: destination.longitude,
          );
      final durationSeconds =
          (route['duration'] as num?)?.toDouble() ??
          _estimateDurationSeconds(distanceMeters, mode);

      final steps = <RouteStep>[];
      final legs = route['legs'];
      if (legs is List && legs.isNotEmpty) {
        final firstLeg = legs.first;
        final rawSteps = firstLeg is Map<String, dynamic>
            ? firstLeg['steps']
            : null;
        if (rawSteps is List) {
          for (final rawStep in rawSteps) {
            if (rawStep is! Map<String, dynamic>) continue;
            final maneuver = rawStep['maneuver'];
            final maneuverMap = maneuver is Map<String, dynamic>
                ? maneuver
                : const <String, dynamic>{};
            final type = (maneuverMap['type'] ?? 'continue').toString();
            final modifier = maneuverMap['modifier']?.toString();
            final streetName = (rawStep['name'] ?? '').toString().trim();
            final rawLoc = maneuverMap['location'];
            var stepLoc = origin;
            if (rawLoc is List && rawLoc.length >= 2) {
              final lng = (rawLoc[0] as num?)?.toDouble();
              final lat = (rawLoc[1] as num?)?.toDouble();
              if (lat != null && lng != null) {
                stepLoc = LatLng(lat, lng);
              }
            }

            steps.add(
              RouteStep(
                instruction: formatIndonesianInstruction(
                  type: type,
                  modifier: modifier,
                  streetName: streetName,
                ),
                distanceMeters: (rawStep['distance'] as num?)?.toDouble() ?? 0,
                durationSeconds: (rawStep['duration'] as num?)?.toDouble() ?? 0,
                maneuverType: type,
                maneuverModifier: modifier,
                location: stepLoc,
              ),
            );
          }
        }
      }

      return CafeRouteResult(
        points: points,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
        steps: steps,
        mode: mode,
      );
    } catch (_) {
      return _buildFallbackRoute(origin, destination, mode);
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  CafeRouteResult _buildFallbackRoute(
    LatLng origin,
    LatLng destination,
    TravelMode mode,
  ) {
    final distanceMeters = calculateDistanceMeters(
      lat1: origin.latitude,
      lng1: origin.longitude,
      lat2: destination.latitude,
      lng2: destination.longitude,
    );
    final durationSeconds = _estimateDurationSeconds(distanceMeters, mode);
    return CafeRouteResult(
      points: [origin, destination],
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      mode: mode,
      isFallbackDirectLine: true,
      steps: [
        RouteStep(
          instruction: 'Menuju titik lokasi kafe (garis lurus estimasi)',
          distanceMeters: distanceMeters,
          durationSeconds: durationSeconds,
          maneuverType: 'depart',
          location: origin,
        ),
        RouteStep(
          instruction: 'Tiba di tujuan',
          distanceMeters: 0,
          durationSeconds: 0,
          maneuverType: 'arrive',
          location: destination,
        ),
      ],
    );
  }

  double _estimateDurationSeconds(double distanceMeters, TravelMode mode) {
    final metersPerSecond = mode == TravelMode.walking ? 1.35 : 8.33;
    return (distanceMeters / metersPerSecond).clamp(30.0, 86400.0);
  }
}

String formatIndonesianInstruction({
  required String type,
  String? modifier,
  String streetName = '',
}) {
  final suffix = streetName.isNotEmpty ? ' ke $streetName' : '';
  final mod = (modifier ?? '').toLowerCase();

  switch (type) {
    case 'depart':
      return streetName.isNotEmpty
          ? 'Mulai perjalanan melalui $streetName'
          : 'Mulai perjalanan dari lokasimu';
    case 'arrive':
      return 'Tiba di tujuan';
    case 'roundabout':
    case 'rotary':
      return 'Masuk bundaran$suffix';
    case 'uturn':
      return 'Putar balik$suffix';
    case 'merge':
      return 'Gabung jalur$suffix';
    case 'fork':
      if (mod.contains('left')) return 'Ambil cabang kiri$suffix';
      if (mod.contains('right')) return 'Ambil cabang kanan$suffix';
      return 'Ikuti jalur utama$suffix';
    case 'turn':
    case 'end of road':
    case 'off ramp':
    case 'on ramp':
      if (mod == 'uturn') return 'Putar balik$suffix';
      if (mod.contains('slight left')) return 'Belok sedikit ke kiri$suffix';
      if (mod.contains('sharp left')) return 'Belok tajam ke kiri$suffix';
      if (mod.contains('left')) return 'Belok kiri$suffix';
      if (mod.contains('slight right')) return 'Belok sedikit ke kanan$suffix';
      if (mod.contains('sharp right')) return 'Belok tajam ke kanan$suffix';
      if (mod.contains('right')) return 'Belok kanan$suffix';
      return 'Lurus terus$suffix';
    case 'new name':
    case 'continue':
    default:
      if (mod.contains('left')) return 'Tetap di kiri$suffix';
      if (mod.contains('right')) return 'Tetap di kanan$suffix';
      return 'Lurus terus$suffix';
  }
}

String formatRouteDuration(double durationSeconds) {
  final totalMinutes = (durationSeconds / 60.0).ceil().clamp(1, 9999);
  if (totalMinutes < 60) {
    return '~$totalMinutes mnt';
  }
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (minutes == 0) {
    return '$hours jam';
  }
  return '$hours jam $minutes mnt';
}

final routeServiceProvider = Provider<OsrmRouteService>(
  (ref) => OsrmRouteService(),
);
