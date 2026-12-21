import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/wfc_telemetry_section.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/workspace_gallery.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/collections/presentation/widgets/save_to_collection_sheet.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/explore_cafes_provider.dart';
import 'package:loka/features/routing/presentation/screens/cafe_route_screen.dart';

class CafeDetailScreen extends ConsumerWidget {
  const CafeDetailScreen({
    super.key,
    required this.cafeId,
    this.initialCafe,
    this.enableNetworkTiles = true,
  });

  final String cafeId;
  final CafeSpot? initialCafe;
  final bool enableNetworkTiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initialCafe != null) {
      return _CafeDetailBody(
        cafe: initialCafe!,
        enableNetworkTiles: enableNetworkTiles,
      );
    }

    final cafeAsync = ref.watch(cafeByIdProvider(cafeId));
    final cafe = cafeAsync.valueOrNull;

    if (cafe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil Spot WFC')),
        body: cafeAsync.when(
          data: (_) => const Center(child: Text('Spot tidak ditemukan.')),
          loading: () => const Padding(
            padding: EdgeInsets.all(LokaSpacing.md),
            child: Column(
              children: [
                SkeletonBox(height: 180),
                SizedBox(height: LokaSpacing.md),
                SkeletonBox(height: 120),
                SizedBox(height: LokaSpacing.md),
                SkeletonBox(height: 180),
              ],
            ),
          ),
          error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
        ),
      );
    }

    return _CafeDetailBody(
      cafe: cafe,
      enableNetworkTiles: enableNetworkTiles,
    );
  }
}

class _CafeDetailBody extends ConsumerWidget {
  const _CafeDetailBody({
    required this.cafe,
    required this.enableNetworkTiles,
  });

  final CafeSpot cafe;
  final bool enableNetworkTiles;

  void _openInAppRoute(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CafeRouteScreen(
          cafe: cafe,
          enableNetworkTiles: enableNetworkTiles,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final savedCafeIds = ref.watch(savedCafeIdsProvider);
    final isSaved = savedCafeIds.contains(cafe.id);
    final isOpen = isCafeOpenAt(
      openTime: cafe.openTime,
      closeTime: cafe.closeTime,
      is24Hours: cafe.is24Hours,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(cafe.district),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: LokaSpacing.sm),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(LokaRadii.pill),
                ),
                child: Text(
                  'Skor WFC ${cafe.wfcScore}/100',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LokaSpacing.md,
          LokaSpacing.sm,
          LokaSpacing.md,
          104,
        ),
        children: [
          // Header: Name, Tagline, Address & Open Status
          Text(cafe.name, style: theme.textTheme.headlineSmall),
          if (cafe.tagline.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              cafe.tagline,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: LokaSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${cafe.address} · ${formatDistance(cafe.distanceMeters)}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOpen ? semantic.good : semantic.poor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${isOpen ? 'Sedang Buka' : 'Tutup'} · ${formatOperatingHours(openTime: cafe.openTime, closeTime: cafe.closeTime, is24Hours: cafe.is24Hours)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isOpen
                      ? semantic.good
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),

          const SizedBox(height: LokaSpacing.md),

          // Categorized Workspace Photos
          WorkspaceGallery(cafe: cafe),

          const SizedBox(height: LokaSpacing.md),

          // Objective WFC Telemetry & Musholla/Facilities
          WfcTelemetrySection(cafe: cafe),

          const SizedBox(height: LokaSpacing.md),

          // Community Verification Reports -> dedicated Speedtest tab
          CommunitySignalsList(
            cafe: cafe,
            onContribute: () =>
                GoRouter.maybeOf(context)?.go('/speedtest?cafeId=${cafe.id}'),
          ),

          const SizedBox(height: LokaSpacing.md),

          // Visitor Ratings & Reviews -> dedicated Kontribusi tab
          _CafeRatingsCard(cafe: cafe),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            LokaSpacing.md,
            LokaSpacing.sm,
            LokaSpacing.md,
            LokaSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      showSaveToCollectionSheet(context, ref, cafe),
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_add_outlined,
                  ),
                  label: Text(isSaved ? 'Tersimpan' : 'Simpan'),
                ),
              ),
              const SizedBox(width: LokaSpacing.sm),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _openInAppRoute(context),
                  icon: const Icon(Icons.directions_rounded),
                  label: const Text('Buka Rute'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CafeRatingsCard extends ConsumerWidget {
  const _CafeRatingsCard({required this.cafe});

  final CafeSpot cafe;
  static const _starColor = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reviewsAsync = ref.watch(cafeReviewsProvider(cafe.id));
    final reviews = reviewsAsync.valueOrNull ?? const [];

    final averageRating = reviews.isEmpty
        ? null
        : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(LokaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Penilaian Pengunjung',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        averageRating != null
                            ? '${averageRating.toStringAsFixed(1)}/5 · ${reviews.length} penilaian'
                            : 'Belum ada penilaian kunjungan',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => GoRouter.maybeOf(context)?.go(
                    '/contribute?cafeId=${cafe.id}',
                  ),
                  icon: const Icon(Icons.star_rounded, size: 16),
                  label: const Text('Beri Rating'),
                ),
              ],
            ),
            if (reviews.isNotEmpty) ...[
              const SizedBox(height: LokaSpacing.sm),
              ...reviews.take(3).map(
                (review) => Padding(
                  padding: const EdgeInsets.only(bottom: LokaSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            review.reviewerName,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(width: 8),
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < review.rating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 14,
                              color: i < review.rating
                                  ? _starColor
                                  : theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                      if (review.reviewText != null &&
                          review.reviewText!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            review.reviewText!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: LokaSpacing.xs),
                child: Text(
                  'Sudah pernah WFC di sini? Bagikan rating bintang dan ulasanmu di menu Kontribusi.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
