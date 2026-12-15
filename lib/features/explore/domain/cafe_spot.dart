import 'package:flutter/foundation.dart';

enum OutletAvailability {
  abundant('abundant', 'Banyak', 'Tersedia di hampir tiap meja'),
  moderate('moderate', 'Cukup', 'Tersedia di sebagian meja'),
  scarce('scarce', 'Terbatas', 'Hanya beberapa titik');

  const OutletAvailability(this.dbValue, this.label, this.description);

  final String dbValue;
  final String label;
  final String description;

  static OutletAvailability fromDb(String? value) {
    return OutletAvailability.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => OutletAvailability.moderate,
    );
  }
}

enum NoiseLevel {
  quiet('quiet', 'Tenang', 'Ideal buat meeting online & deep work'),
  moderate('moderate', 'Sedang', 'Suasana kafe normal, nyaman pakai earphone'),
  lively('lively', 'Ramai', 'Lebih cocok nongkrong atau kerja santai');

  const NoiseLevel(this.dbValue, this.label, this.description);

  final String dbValue;
  final String label;
  final String description;

  static NoiseLevel fromDb(String? value) {
    return NoiseLevel.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => NoiseLevel.moderate,
    );
  }
}

enum PhotoCategory {
  workspace('workspace', 'Meja Kerja'),
  outlets('outlets', 'Colokan'),
  ambience('ambience', 'Suasana'),
  menu('menu', 'Menu');

  const PhotoCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PhotoCategory fromDb(String? value) {
    return PhotoCategory.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => PhotoCategory.workspace,
    );
  }
}

@immutable
class CafePhoto {
  const CafePhoto({
    required this.id,
    required this.url,
    required this.category,
    this.caption,
  });

  final String id;
  final String url;
  final PhotoCategory category;
  final String? caption;

  factory CafePhoto.fromJson(Map<String, dynamic> json) {
    return CafePhoto(
      id: (json['id'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      category: PhotoCategory.fromDb(json['category']?.toString()),
      caption: json['caption']?.toString(),
    );
  }
}

@immutable
class CafeReport {
  const CafeReport({
    required this.id,
    required this.reporterName,
    required this.createdAt,
    this.wifiDownMbps,
    this.wifiUpMbps,
    this.outletAvailability,
    this.noiseLevel,
    this.note,
  });

  final String id;
  final String reporterName;
  final DateTime createdAt;
  final double? wifiDownMbps;
  final double? wifiUpMbps;
  final OutletAvailability? outletAvailability;
  final NoiseLevel? noiseLevel;
  final String? note;

  factory CafeReport.fromJson(Map<String, dynamic> json) {
    return CafeReport(
      id: (json['id'] ?? '').toString(),
      reporterName: (json['reporter_name'] ?? 'Warga WFC').toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      wifiDownMbps: (json['wifi_down_mbps'] as num?)?.toDouble(),
      wifiUpMbps: (json['wifi_up_mbps'] as num?)?.toDouble(),
      outletAvailability: json['outlet_availability'] != null
          ? OutletAvailability.fromDb(json['outlet_availability'].toString())
          : null,
      noiseLevel: json['noise_level'] != null
          ? NoiseLevel.fromDb(json['noise_level'].toString())
          : null,
      note: json['note']?.toString(),
    );
  }
}

@immutable
class CafeSpot {
  const CafeSpot({
    required this.id,
    required this.name,
    required this.slug,
    required this.tagline,
    required this.address,
    required this.district,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.avgWifiDownMbps,
    required this.avgWifiUpMbps,
    required this.outletAvailability,
    required this.noiseLevel,
    required this.minMenuPriceIdr,
    required this.openTime,
    required this.closeTime,
    required this.is24Hours,
    required this.isLateNight,
    required this.hasMusholla,
    required this.hasMeetingRoom,
    required this.hasIndoorAc,
    required this.hasOutdoorArea,
    required this.hasParkingMotor,
    required this.hasParkingCar,
    required this.peakHours,
    required this.coverPhotoUrl,
    required this.verifiedCount,
    this.wifiStabilityNote,
    this.outletNotes,
    this.noiseNotes,
    this.recommendedMenu,
    this.mushollaNotes,
    this.seatingCapacity,
    this.lastVerifiedAt,
    this.photos = const [],
    this.recentReports = const [],
  });

  final String id;
  final String name;
  final String slug;
  final String tagline;
  final String address;
  final String district;
  final String city;
  final double latitude;
  final double longitude;
  final double distanceMeters;

  // Objective WFC Telemetry
  final double avgWifiDownMbps;
  final double avgWifiUpMbps;
  final String? wifiStabilityNote;
  final OutletAvailability outletAvailability;
  final String? outletNotes;
  final NoiseLevel noiseLevel;
  final String? noiseNotes;

  // Pricing & Hours
  final int minMenuPriceIdr;
  final String? recommendedMenu;
  final String openTime;
  final String closeTime;
  final bool is24Hours;
  final bool isLateNight;

  // Specific Facilities (including Musholla)
  final bool hasMusholla;
  final String? mushollaNotes;
  final bool hasMeetingRoom;
  final bool hasIndoorAc;
  final bool hasOutdoorArea;
  final bool hasParkingMotor;
  final bool hasParkingCar;
  final int? seatingCapacity;

  // Visuals & Peak Hours (24 hourly density values 0..100)
  final List<int> peakHours;
  final String coverPhotoUrl;
  final int verifiedCount;
  final DateTime? lastVerifiedAt;
  final List<CafePhoto> photos;
  final List<CafeReport> recentReports;

  /// Objective productivity score (0–100) derived strictly from WFC signals.
  int get wfcScore {
    final wifiScore = (avgWifiDownMbps / 120.0).clamp(0.0, 1.0) * 40.0;
    final outletScore = switch (outletAvailability) {
      OutletAvailability.abundant => 25.0,
      OutletAvailability.moderate => 16.0,
      OutletAvailability.scarce => 6.0,
    };
    final noiseScore = switch (noiseLevel) {
      NoiseLevel.quiet => 20.0,
      NoiseLevel.moderate => 14.0,
      NoiseLevel.lively => 7.0,
    };
    var bonus = 0.0;
    if (hasMusholla) bonus += 6.0;
    if (hasIndoorAc) bonus += 5.0;
    if (hasMeetingRoom) bonus += 4.0;
    return (wifiScore + outletScore + noiseScore + bonus).round().clamp(0, 100);
  }

  /// Identifies the calmest 3-hour open window from [peakHours] for deep work.
  String get bestFocusWindowLabel {
    if (peakHours.length < 24) return '08:00–11:00';
    var bestStart = 8;
    var bestAvg = 999.0;
    for (var hour = 7; hour <= 20; hour++) {
      final window = [
        peakHours[hour],
        peakHours[(hour + 1) % 24],
        peakHours[(hour + 2) % 24],
      ];
      // Skip hours when cafe is closed (density == 0)
      if (window.any((v) => v <= 0)) continue;
      final avg = (window[0] + window[1] + window[2]) / 3.0;
      if (avg < bestAvg) {
        bestAvg = avg;
        bestStart = hour;
      }
    }
    final startStr = bestStart.toString().padLeft(2, '0');
    final endStr = ((bestStart + 3) % 24).toString().padLeft(2, '0');
    return '$startStr:00–$endStr:00';
  }

  CafeSpot copyWith({double? distanceMeters}) {
    return CafeSpot(
      id: id,
      name: name,
      slug: slug,
      tagline: tagline,
      address: address,
      district: district,
      city: city,
      latitude: latitude,
      longitude: longitude,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      avgWifiDownMbps: avgWifiDownMbps,
      avgWifiUpMbps: avgWifiUpMbps,
      wifiStabilityNote: wifiStabilityNote,
      outletAvailability: outletAvailability,
      outletNotes: outletNotes,
      noiseLevel: noiseLevel,
      noiseNotes: noiseNotes,
      minMenuPriceIdr: minMenuPriceIdr,
      recommendedMenu: recommendedMenu,
      openTime: openTime,
      closeTime: closeTime,
      is24Hours: is24Hours,
      isLateNight: isLateNight,
      hasMusholla: hasMusholla,
      mushollaNotes: mushollaNotes,
      hasMeetingRoom: hasMeetingRoom,
      hasIndoorAc: hasIndoorAc,
      hasOutdoorArea: hasOutdoorArea,
      hasParkingMotor: hasParkingMotor,
      hasParkingCar: hasParkingCar,
      seatingCapacity: seatingCapacity,
      peakHours: peakHours,
      coverPhotoUrl: coverPhotoUrl,
      verifiedCount: verifiedCount,
      lastVerifiedAt: lastVerifiedAt,
      photos: photos,
      recentReports: recentReports,
    );
  }

  factory CafeSpot.fromJson(Map<String, dynamic> json) {
    final rawPeak = (json['peak_hours'] as List?) ?? const [];
    final peakList = rawPeak.map((e) => (e as num).round()).toList();

    final rawPhotos = (json['photos'] as List?) ?? const [];
    final photosList = rawPhotos
        .whereType<Map<String, dynamic>>()
        .map(CafePhoto.fromJson)
        .toList();

    final rawReports = (json['recent_reports'] as List?) ?? const [];
    final reportsList = rawReports
        .whereType<Map<String, dynamic>>()
        .map(CafeReport.fromJson)
        .toList();

    return CafeSpot(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      district: (json['district'] ?? '').toString(),
      city: (json['city'] ?? 'Semarang').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? -6.9932,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 110.4203,
      distanceMeters: (json['distance_meters'] as num?)?.toDouble() ?? 0,
      avgWifiDownMbps: (json['avg_wifi_down_mbps'] as num?)?.toDouble() ?? 0,
      avgWifiUpMbps: (json['avg_wifi_up_mbps'] as num?)?.toDouble() ?? 0,
      wifiStabilityNote: json['wifi_stability_note']?.toString(),
      outletAvailability: OutletAvailability.fromDb(
        json['outlet_availability']?.toString(),
      ),
      outletNotes: json['outlet_notes']?.toString(),
      noiseLevel: NoiseLevel.fromDb(json['noise_level']?.toString()),
      noiseNotes: json['noise_notes']?.toString(),
      minMenuPriceIdr: (json['min_menu_price_idr'] as num?)?.toInt() ?? 20000,
      recommendedMenu: json['recommended_menu']?.toString(),
      openTime: (json['open_time'] ?? '08:00').toString(),
      closeTime: (json['close_time'] ?? '22:00').toString(),
      is24Hours: json['is_24_hours'] == true,
      isLateNight: json['is_late_night'] == true,
      hasMusholla: json['has_musholla'] == true,
      mushollaNotes: json['musholla_notes']?.toString(),
      hasMeetingRoom: json['has_meeting_room'] == true,
      hasIndoorAc: json['has_indoor_ac'] != false,
      hasOutdoorArea: json['has_outdoor_area'] == true,
      hasParkingMotor: json['has_parking_motor'] != false,
      hasParkingCar: json['has_parking_car'] == true,
      seatingCapacity: (json['seating_capacity'] as num?)?.toInt(),
      peakHours: peakList.length == 24
          ? peakList
          : List<int>.filled(24, 30),
      coverPhotoUrl: (json['cover_photo_url'] ?? '').toString(),
      verifiedCount: (json['verified_count'] as num?)?.toInt() ?? 0,
      lastVerifiedAt: DateTime.tryParse(
        json['last_verified_at']?.toString() ?? '',
      ),
      photos: photosList,
      recentReports: reportsList,
    );
  }
}
