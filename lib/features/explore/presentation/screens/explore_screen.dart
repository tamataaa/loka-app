import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/cafe_repository_provider.dart';
import 'package:loka/features/explore/presentation/providers/explore_cafes_provider.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';
import 'package:loka/features/explore/presentation/providers/wfc_filter_provider.dart';
import 'package:loka/features/explore/presentation/widgets/cafe_list_view.dart';
import 'package:loka/features/explore/presentation/widgets/cafe_preview_carousel.dart';
import 'package:loka/features/explore/presentation/widgets/loka_map_view.dart';
import 'package:loka/features/explore/presentation/widgets/quick_filter_bar.dart';
import 'package:loka/features/explore/presentation/widgets/wfc_filter_sheet.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, this.enableNetworkTiles = true});

  final bool enableNetworkTiles;

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final MapController _mapController = MapController();
  late final PageController _pageController;
  bool _followUserGps = true;
  bool _hasCenteredOnFirstGps = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.90);
    if (widget.enableNetworkTiles) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(locationProvider.notifier).ensureLiveLocation(silent: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _focusCafeOnMap(CafeSpot cafe, List<CafeSpot> cafes) {
    if (_followUserGps) {
      setState(() => _followUserGps = false);
    }
    ref.read(selectedCafeIdProvider.notifier).state = cafe.id;
    try {
      _mapController.move(LatLng(cafe.latitude, cafe.longitude), 14.2);
    } catch (_) {
      // MapController might not be mounted in List mode
    }
    final index = cafes.indexWhere((c) => c.id == cafe.id);
    if (index >= 0 && _pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openCafeDetail(CafeSpot cafe) {
    context.push('/cafe/${cafe.id}', extra: cafe);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final location = ref.watch(locationProvider);
    final cafesAsync = ref.watch(exploreCafesProvider);
    final selectedCafeId = ref.watch(selectedCafeIdProvider);
    final viewMode = ref.watch(exploreViewModeProvider);
    final isSupabase = ref.watch(isSupabaseActiveProvider);

    ref.listen<UserLocationState>(locationProvider, (prev, next) {
      if (next.statusMessage != null &&
          next.statusMessage != prev?.statusMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.statusMessage!),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (next.isLiveGps &&
          (prev?.latitude != next.latitude ||
              prev?.longitude != next.longitude ||
              prev?.isLiveGps != next.isLiveGps)) {
        if (!_hasCenteredOnFirstGps) {
          _hasCenteredOnFirstGps = true;
          if (!_followUserGps) {
            setState(() => _followUserGps = true);
          }
          try {
            _mapController.move(LatLng(next.latitude, next.longitude), 15.0);
          } catch (_) {}
        } else if (_followUserGps) {
          try {
            final currentZoom = _mapController.camera.zoom;
            _mapController.move(
              LatLng(next.latitude, next.longitude),
              currentZoom,
            );
          } catch (_) {}
        }
      } else if (!next.isLiveGps &&
          (prev?.latitude != next.latitude ||
              prev?.longitude != next.longitude)) {
        try {
          _mapController.move(LatLng(next.latitude, next.longitude), 13.4);
        } catch (_) {}
      }
    });

    ref.listen<AsyncValue<List<CafeSpot>>>(exploreCafesProvider, (prev, next) {
      final cafes = next.valueOrNull;
      if (cafes == null) return;
      if (cafes.isEmpty) {
        ref.read(selectedCafeIdProvider.notifier).state = null;
        return;
      }
      final currentSelected = ref.read(selectedCafeIdProvider);
      if (currentSelected == null || !cafes.any((c) => c.id == currentSelected)) {
        ref.read(selectedCafeIdProvider.notifier).state = cafes.first.id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(0);
          }
        });
      }
    });

    final cafesList = cafesAsync.valueOrNull ?? const <CafeSpot>[];
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    if (viewMode == ExploreViewMode.list) {
      return SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: LokaSpacing.xs),
            QuickFilterBar(
              onOpenFullFilter: () => showWfcFilterSheet(context),
              resultCount: cafesAsync.valueOrNull?.length,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LokaSpacing.md,
                LokaSpacing.sm,
                LokaSpacing.md,
                LokaSpacing.xxs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${cafesList.length} spot WFC · ${location.label}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (!isSupabase) _DemoModeTag(),
                ],
              ),
            ),
            Expanded(
              child: cafesAsync.when(
                data: (cafes) => CafeListView(
                  cafes: cafes,
                  onOpenDetail: _openCafeDetail,
                  onResetFilters: () => ref
                      .read(wfcFilterProvider.notifier)
                      .resetFilters(keepSearch: false),
                ),
                loading: () => const _LoadingListSkeleton(),
                error: (err, _) => _ErrorState(
                  message: err.toString(),
                  onRetry: () => ref.invalidate(exploreCafesProvider),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Default: Full-bleed real-time interactive Map view
    return Stack(
      children: [
        Positioned.fill(
          child: LokaMapView(
            mapController: _mapController,
            location: location,
            cafes: cafesList,
            selectedCafeId:
                selectedCafeId ??
                (cafesList.isNotEmpty ? cafesList.first.id : null),
            enableNetworkTiles: widget.enableNetworkTiles,
            isFollowingUser: _followUserGps,
            onUserPan: () {
              if (_followUserGps && mounted) {
                setState(() => _followUserGps = false);
              }
            },
            onSelectCafe: (cafe) => _focusCafeOnMap(cafe, cafesList),
            onTapMapBackground: () => FocusScope.of(context).unfocus(),
            onRequestGps: () {
              setState(() => _followUserGps = true);
              if (location.isLiveGps) {
                try {
                  _mapController.move(
                    LatLng(location.latitude, location.longitude),
                    15.5,
                  );
                } catch (_) {}
              }
              ref.read(locationProvider.notifier).requestLiveLocation();
            },
          ),
        ),
        // Floating top bar (Search + Quick Filter Chips + Semarang status pill)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: LokaSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuickFilterBar(
                    onOpenFullFilter: () => showWfcFilterSheet(context),
                    resultCount: cafesAsync.valueOrNull?.length,
                  ),
                  const SizedBox(height: LokaSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LokaSpacing.md,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface.withValues(
                                alpha: 0.96,
                              ),
                              borderRadius: BorderRadius.circular(
                                LokaRadii.pill,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x140D2E2A),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: location.isLiveGps
                                        ? semantic.good
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    '${cafesList.length} spot · ${location.label}',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isSupabase) ...[
                          const SizedBox(width: LokaSpacing.xs),
                          _DemoModeTag(),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Bottom synced summary card carousel (or empty/loading state)
        Positioned(
          left: 0,
          right: 0,
          bottom: bottomInset + LokaSpacing.xs,
          child: cafesAsync.when(
            data: (cafes) {
              if (cafes.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LokaSpacing.md,
                    vertical: LokaSpacing.xs,
                  ),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(LokaSpacing.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tidak ada spot yang cocok',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ubah atau reset filter.',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: LokaSpacing.sm),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FilledButton(
                                onPressed: () => ref
                                    .read(wfcFilterProvider.notifier)
                                    .resetFilters(keepSearch: false),
                                child: const Text('Reset'),
                              ),
                              if (location.isLiveGps) ...[
                                const SizedBox(height: 4),
                                OutlinedButton(
                                  onPressed: () => ref
                                      .read(locationProvider.notifier)
                                      .resetToSemarangCenter(),
                                  child: const Text('Ke Semarang'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return CafePreviewCarousel(
                pageController: _pageController,
                cafes: cafes,
                selectedCafeId: selectedCafeId ?? cafes.first.id,
                onPageChanged: (index) {
                  if (index < 0 || index >= cafes.length) return;
                  if (_followUserGps) {
                    setState(() => _followUserGps = false);
                  }
                  final focused = cafes[index];
                  ref.read(selectedCafeIdProvider.notifier).state = focused.id;
                  try {
                    _mapController.move(
                      LatLng(focused.latitude, focused.longitude),
                      13.8,
                    );
                  } catch (_) {}
                },
                onOpenDetail: _openCafeDetail,
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(LokaSpacing.md),
              child: SkeletonBox(height: 176, borderRadius: LokaRadii.lg),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: _ErrorState(
                message: err.toString(),
                onRetry: () => ref.invalidate(exploreCafesProvider),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DemoModeTag extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
      ),
      child: Text(
        'Data Seed Semarang',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LoadingListSkeleton extends StatelessWidget {
  const _LoadingListSkeleton();

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        LokaSpacing.md,
        LokaSpacing.md,
        LokaSpacing.md,
        bottomInset + LokaSpacing.md,
      ),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: LokaSpacing.sm),
      itemBuilder: (_, _) =>
          const SkeletonBox(height: 168, borderRadius: LokaRadii.lg),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(LokaSpacing.md),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(width: LokaSpacing.sm),
            Expanded(child: Text(message, maxLines: 2)),
            TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}
