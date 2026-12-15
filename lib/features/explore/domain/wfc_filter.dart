import 'package:flutter/foundation.dart';

import 'cafe_spot.dart';

enum CafeSortOption {
  nearest('Terdekat'),
  fastestWifi('Wi-Fi Tercepat'),
  bestWfcScore('Skor WFC Terbaik'),
  lowestPrice('Menu Termurah');

  const CafeSortOption(this.label);
  final String label;
}

@immutable
class WfcFilter {
  const WfcFilter({
    this.searchQuery = '',
    this.minWifiMbps = 0,
    this.outletLevels = const {},
    this.noiseLevels = const {},
    this.maxMinPriceIdr,
    this.onlyLateNight = false,
    this.onlyWithMusholla = false,
    this.onlyWithMeetingRoom = false,
    this.onlyIndoorAc = false,
    this.sortBy = CafeSortOption.nearest,
  });

  final String searchQuery;
  final double minWifiMbps;
  final Set<OutletAvailability> outletLevels;
  final Set<NoiseLevel> noiseLevels;
  final int? maxMinPriceIdr;
  final bool onlyLateNight;
  final bool onlyWithMusholla;
  final bool onlyWithMeetingRoom;
  final bool onlyIndoorAc;
  final CafeSortOption sortBy;

  int get activeFilterCount {
    var count = 0;
    if (minWifiMbps > 0) count++;
    if (outletLevels.isNotEmpty) count++;
    if (noiseLevels.isNotEmpty) count++;
    if (maxMinPriceIdr != null) count++;
    if (onlyLateNight) count++;
    if (onlyWithMusholla) count++;
    if (onlyWithMeetingRoom) count++;
    if (onlyIndoorAc) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0 || searchQuery.isNotEmpty;

  bool matches(CafeSpot cafe) {
    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final matchesText =
          cafe.name.toLowerCase().contains(query) ||
          cafe.district.toLowerCase().contains(query) ||
          cafe.address.toLowerCase().contains(query) ||
          cafe.tagline.toLowerCase().contains(query);
      if (!matchesText) return false;
    }

    if (cafe.avgWifiDownMbps < minWifiMbps) return false;

    if (outletLevels.isNotEmpty &&
        !outletLevels.contains(cafe.outletAvailability)) {
      return false;
    }

    if (noiseLevels.isNotEmpty && !noiseLevels.contains(cafe.noiseLevel)) {
      return false;
    }

    if (maxMinPriceIdr != null && cafe.minMenuPriceIdr > maxMinPriceIdr!) {
      return false;
    }

    if (onlyLateNight && !cafe.isLateNight && !cafe.is24Hours) return false;
    if (onlyWithMusholla && !cafe.hasMusholla) return false;
    if (onlyWithMeetingRoom && !cafe.hasMeetingRoom) return false;
    if (onlyIndoorAc && !cafe.hasIndoorAc) return false;

    return true;
  }

  List<CafeSpot> sortCafes(List<CafeSpot> cafes) {
    final copy = List<CafeSpot>.of(cafes);
    switch (sortBy) {
      case CafeSortOption.nearest:
        copy.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
      case CafeSortOption.fastestWifi:
        copy.sort((a, b) => b.avgWifiDownMbps.compareTo(a.avgWifiDownMbps));
      case CafeSortOption.bestWfcScore:
        copy.sort((a, b) => b.wfcScore.compareTo(a.wfcScore));
      case CafeSortOption.lowestPrice:
        copy.sort((a, b) => a.minMenuPriceIdr.compareTo(b.minMenuPriceIdr));
    }
    return copy;
  }

  WfcFilter copyWith({
    String? searchQuery,
    double? minWifiMbps,
    Set<OutletAvailability>? outletLevels,
    Set<NoiseLevel>? noiseLevels,
    int? maxMinPriceIdr,
    bool clearMaxPrice = false,
    bool? onlyLateNight,
    bool? onlyWithMusholla,
    bool? onlyWithMeetingRoom,
    bool? onlyIndoorAc,
    CafeSortOption? sortBy,
  }) {
    return WfcFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      minWifiMbps: minWifiMbps ?? this.minWifiMbps,
      outletLevels: outletLevels ?? this.outletLevels,
      noiseLevels: noiseLevels ?? this.noiseLevels,
      maxMinPriceIdr: clearMaxPrice
          ? null
          : (maxMinPriceIdr ?? this.maxMinPriceIdr),
      onlyLateNight: onlyLateNight ?? this.onlyLateNight,
      onlyWithMusholla: onlyWithMusholla ?? this.onlyWithMusholla,
      onlyWithMeetingRoom: onlyWithMeetingRoom ?? this.onlyWithMeetingRoom,
      onlyIndoorAc: onlyIndoorAc ?? this.onlyIndoorAc,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}
