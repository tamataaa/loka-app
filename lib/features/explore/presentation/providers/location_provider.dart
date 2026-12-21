import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:loka/core/config/env_config.dart';

@immutable
class UserLocationState {
  const UserLocationState({
    required this.latitude,
    required this.longitude,
    required this.label,
    this.isLiveGps = false,
    this.isLocating = false,
    this.accuracyMeters,
    this.headingDegrees,
    this.speedMps,
    this.statusMessage,
  });

  final double latitude;
  final double longitude;
  final String label;
  final bool isLiveGps;
  final bool isLocating;
  final double? accuracyMeters;
  final double? headingDegrees;
  final double? speedMps;
  final String? statusMessage;

  static const semarangDefault = UserLocationState(
    latitude: EnvConfig.defaultLatitude,
    longitude: EnvConfig.defaultLongitude,
    label: 'Simpang Lima, Semarang',
  );

  UserLocationState copyWith({
    double? latitude,
    double? longitude,
    String? label,
    bool? isLiveGps,
    bool? isLocating,
    double? accuracyMeters,
    double? headingDegrees,
    double? speedMps,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return UserLocationState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      label: label ?? this.label,
      isLiveGps: isLiveGps ?? this.isLiveGps,
      isLocating: isLocating ?? this.isLocating,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      headingDegrees: headingDegrees ?? this.headingDegrees,
      speedMps: speedMps ?? this.speedMps,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class LocationNotifier extends Notifier<UserLocationState> {
  StreamSubscription<Position>? _positionSub;
  bool _hasAttemptedAutoGps = false;

  @override
  UserLocationState build() {
    ref.onDispose(() {
      _positionSub?.cancel();
      _positionSub = null;
    });
    return UserLocationState.semarangDefault;
  }

  LocationSettings _buildLiveLocationSettings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
        intervalDuration: const Duration(seconds: 2),
      );
    }
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 2,
    );
  }

  UserLocationState _stateFromPosition(Position pos) {
    final hasAccuracy = pos.accuracy > 0;
    final hasValidHeading =
        pos.heading >= 0 &&
        pos.heading <= 360 &&
        (pos.speed >= 0.5 || pos.heading > 0);
    return UserLocationState(
      latitude: pos.latitude,
      longitude: pos.longitude,
      isLiveGps: true,
      isLocating: false,
      accuracyMeters: hasAccuracy ? pos.accuracy : null,
      headingDegrees: hasValidHeading ? pos.heading : null,
      speedMps: pos.speed >= 0 ? pos.speed : null,
      label: hasAccuracy ? 'GPS Aktif (±${pos.accuracy.round()} m)' : 'GPS Aktif',
    );
  }

  Future<void> ensureLiveLocation({bool silent = false}) async {
    if (state.isLiveGps || state.isLocating) return;
    if (silent && _hasAttemptedAutoGps) return;
    _hasAttemptedAutoGps = true;
    await _acquireLiveLocation(silent: silent);
  }

  Future<void> requestLiveLocation() async {
    _hasAttemptedAutoGps = true;
    await _acquireLiveLocation(silent: false);
  }

  Future<void> _acquireLiveLocation({required bool silent}) async {
    state = state.copyWith(isLocating: true, clearStatus: true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          isLocating: false,
          statusMessage: silent
              ? null
              : 'GPS nonaktif. Menampilkan area default Kota Semarang.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLocating: false,
          statusMessage: silent
              ? null
              : 'Izin lokasi belum diberikan. Menggunakan pusat Kota Semarang.',
        );
        return;
      }

      // Emit last-known fix immediately for fast realistic pointer placement.
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          state = _stateFromPosition(lastKnown).copyWith(isLocating: true);
        }
      } catch (_) {
        // Unsupported on some platforms (e.g., web).
      }

      await _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: _buildLiveLocationSettings(),
      ).listen(
        (updated) {
          state = _stateFromPosition(updated);
        },
        onError: (_) {
          // Keep last known valid GPS fix without disturbing the user.
        },
      );

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 10),
        ),
      );
      state = _stateFromPosition(pos);
    } catch (_) {
      state = state.copyWith(
        isLocating: false,
        statusMessage: silent
            ? null
            : 'Gagal membaca GPS. Menampilkan area default Kota Semarang.',
      );
    }
  }

  void resetToSemarangCenter() {
    _positionSub?.cancel();
    _positionSub = null;
    _hasAttemptedAutoGps = true;
    state = UserLocationState.semarangDefault;
  }
}

final locationProvider = NotifierProvider<LocationNotifier, UserLocationState>(
  LocationNotifier.new,
);

/// Stabilized anchor (~110 m grid) used for Supabase cafe queries so continuous
/// real-time GPS updates animate the pointer smoothly without refetch flicker.
final cafeQueryAnchorProvider =
    Provider<({double latitude, double longitude, bool isLiveGps})>((ref) {
      final location = ref.watch(locationProvider);
      return (
        latitude: (location.latitude * 1000).round() / 1000.0,
        longitude: (location.longitude * 1000).round() / 1000.0,
        isLiveGps: location.isLiveGps,
      );
    });
