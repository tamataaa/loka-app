import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/explore_cafes_provider.dart';
import 'package:loka/features/explore/presentation/providers/wfc_filter_provider.dart';

class QuickFilterBar extends ConsumerStatefulWidget {
  const QuickFilterBar({
    super.key,
    required this.onOpenFullFilter,
    required this.resultCount,
  });

  final VoidCallback onOpenFullFilter;
  final int? resultCount;

  @override
  ConsumerState<QuickFilterBar> createState() => _QuickFilterBarState();
}

class _QuickFilterBarState extends ConsumerState<QuickFilterBar> {
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(wfcFilterProvider).searchQuery,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        ref.read(wfcFilterProvider.notifier).setSearchQuery(value);
      }
    });
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    ref.read(wfcFilterProvider.notifier).setSearchQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(wfcFilterProvider);
    final filterNotifier = ref.read(wfcFilterProvider.notifier);
    final viewMode = ref.watch(exploreViewModeProvider);

    ref.listen<String>(
      wfcFilterProvider.select((f) => f.searchQuery),
      (prev, next) {
        if (next != _searchController.text) {
          _searchDebounce?.cancel();
          _searchController.value = TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          );
        }
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top search pill + Precision Filter + Map/List Toggle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: LokaSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(LokaRadii.pill),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x180D2E2A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (context, value, _) {
                      return TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        onSubmitted: _onSearchSubmitted,
                        textInputAction: TextInputAction.search,
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          filled: false,
                          hintText: 'Cari spot WFC di Semarang...',
                          hintStyle: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 21,
                          ),
                          suffixIcon: value.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    _searchController.clear();
                                    filterNotifier.setSearchQuery('');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: LokaSpacing.sm,
                            vertical: 12,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: LokaSpacing.xs),
              // Precision Filter Sheet trigger
              Tooltip(
                message: 'Filter WFC Presisi',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: filter.activeFilterCount > 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x180D2E2A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: widget.onOpenFullFilter,
                      child: SizedBox(
                        height: 50,
                        width: filter.activeFilterCount > 0 ? 64 : 50,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 21,
                              color: filter.activeFilterCount > 0
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.primary,
                            ),
                            if (filter.activeFilterCount > 0) ...[
                              const SizedBox(width: 4),
                              Text(
                                '${filter.activeFilterCount}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LokaSpacing.xs),
              // Map / List view mode switch
              Tooltip(
                message: viewMode == ExploreViewMode.map
                    ? 'Lihat sebagai daftar'
                    : 'Lihat di peta',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x180D2E2A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        ref.read(exploreViewModeProvider.notifier).state =
                            viewMode == ExploreViewMode.map
                            ? ExploreViewMode.list
                            : ExploreViewMode.map;
                      },
                      child: SizedBox(
                        width: 50,
                        height: 50,
                        child: Icon(
                          viewMode == ExploreViewMode.map
                              ? Icons.view_list_rounded
                              : Icons.map_outlined,
                          size: 21,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LokaSpacing.xs),
        // Horizontally scrollable quick-filter chips
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: LokaSpacing.md),
            children: [
              _QuickFilterChip(
                icon: Icons.mosque_rounded,
                label: 'Ada Musholla',
                selected: filter.onlyWithMusholla,
                onTap: filterNotifier.toggleMusholla,
              ),
              const SizedBox(width: LokaSpacing.xs),
              _QuickFilterChip(
                icon: Icons.wifi_rounded,
                label: '≥ 75 Mbps',
                selected: filter.minWifiMbps >= 75,
                onTap: filterNotifier.toggleFastWifiQuick,
              ),
              const SizedBox(width: LokaSpacing.xs),
              _QuickFilterChip(
                icon: Icons.power_rounded,
                label: 'Colokan Banyak',
                selected: filter.outletLevels.contains(
                  OutletAvailability.abundant,
                ),
                onTap: () =>
                    filterNotifier.toggleOutletLevel(OutletAvailability.abundant),
              ),
              const SizedBox(width: LokaSpacing.xs),
              _QuickFilterChip(
                icon: Icons.volume_off_rounded,
                label: 'Tenang',
                selected: filter.noiseLevels.contains(NoiseLevel.quiet),
                onTap: () => filterNotifier.toggleNoiseLevel(NoiseLevel.quiet),
              ),
              const SizedBox(width: LokaSpacing.xs),
              _QuickFilterChip(
                icon: Icons.nightlight_round,
                label: 'Buka Larut',
                selected: filter.onlyLateNight,
                onTap: filterNotifier.toggleLateNight,
              ),
              const SizedBox(width: LokaSpacing.xs),
              _QuickFilterChip(
                icon: Icons.payments_outlined,
                label: '≤ Rp20rb',
                selected: filter.maxMinPriceIdr == 20000,
                onTap: filterNotifier.toggleBudgetQuick,
              ),
              if (filter.activeFilterCount > 0) ...[
                const SizedBox(width: LokaSpacing.xs),
                ActionChip(
                  avatar: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset'),
                  onPressed: () => filterNotifier.resetFilters(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary
              : Colors.transparent,
          width: selected ? 1.2 : 0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140D2E2A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(LokaRadii.pill),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
