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
    this.statusMessage,
  });

  final double latitude;
  final double longitude;
  final String label;
  final bool isLiveGps;
  final bool isLocating;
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
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return UserLocationState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      label: label ?? this.label,
      isLiveGps: isLiveGps ?? this.isLiveGps,
      isLocating: isLocating ?? this.isLocating,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class LocationNotifier extends Notifier<UserLocationState> {
  @override
  UserLocationState build() => UserLocationState.semarangDefault;

  Future<void> requestLiveLocation() async {
    state = state.copyWith(isLocating: true, clearStatus: true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          isLocating: false,
          statusMessage:
              'GPS nonaktif. Menampilkan area default Kota Semarang.',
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
          statusMessage:
              'Izin lokasi belum diberikan. Menggunakan pusat Kota Semarang.',
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      state = UserLocationState(
        latitude: pos.latitude,
        longitude: pos.longitude,
        label: 'Lokasi GPS Aktif',
        isLiveGps: true,
        isLocating: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLocating: false,
        statusMessage:
            'Gagal membaca GPS. Menampilkan area default Kota Semarang.',
      );
    }
  }

  void resetToSemarangCenter() {
    state = UserLocationState.semarangDefault;
  }
}

final locationProvider = NotifierProvider<LocationNotifier, UserLocationState>(
  LocationNotifier.new,
);
