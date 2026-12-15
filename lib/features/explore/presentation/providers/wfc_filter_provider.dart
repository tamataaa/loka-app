import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';

class WfcFilterNotifier extends Notifier<WfcFilter> {
  @override
  WfcFilter build() => const WfcFilter();

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setMinWifiMbps(double mbps) {
    state = state.copyWith(minWifiMbps: mbps);
  }

  void toggleFastWifiQuick() {
    state = state.copyWith(minWifiMbps: state.minWifiMbps >= 75 ? 0 : 75);
  }

  void toggleOutletLevel(OutletAvailability level) {
    final next = Set<OutletAvailability>.of(state.outletLevels);
    if (!next.add(level)) {
      next.remove(level);
    }
    state = state.copyWith(outletLevels: next);
  }

  void toggleNoiseLevel(NoiseLevel level) {
    final next = Set<NoiseLevel>.of(state.noiseLevels);
    if (!next.add(level)) {
      next.remove(level);
    }
    state = state.copyWith(noiseLevels: next);
  }

  void setMaxMinPrice(int? maxPriceIdr) {
    if (maxPriceIdr == null) {
      state = state.copyWith(clearMaxPrice: true);
    } else {
      state = state.copyWith(maxMinPriceIdr: maxPriceIdr);
    }
  }

  void toggleBudgetQuick() {
    if (state.maxMinPriceIdr == 20000) {
      state = state.copyWith(clearMaxPrice: true);
    } else {
      state = state.copyWith(maxMinPriceIdr: 20000);
    }
  }

  void toggleLateNight() {
    state = state.copyWith(onlyLateNight: !state.onlyLateNight);
  }

  void toggleMusholla() {
    state = state.copyWith(onlyWithMusholla: !state.onlyWithMusholla);
  }

  void toggleMeetingRoom() {
    state = state.copyWith(onlyWithMeetingRoom: !state.onlyWithMeetingRoom);
  }

  void toggleIndoorAc() {
    state = state.copyWith(onlyIndoorAc: !state.onlyIndoorAc);
  }

  void setSortBy(CafeSortOption option) {
    state = state.copyWith(sortBy: option);
  }

  void applyFilter(WfcFilter updated) {
    state = updated;
  }

  void resetFilters({bool keepSearch = true}) {
    state = WfcFilter(searchQuery: keepSearch ? state.searchQuery : '');
  }
}

final wfcFilterProvider = NotifierProvider<WfcFilterNotifier, WfcFilter>(
  WfcFilterNotifier.new,
);
