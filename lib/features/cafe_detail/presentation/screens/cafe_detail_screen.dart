import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/cafe_ml_insights_card.dart';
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
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: canPop ? 8 : LokaSpacing.md,
        leading: canPop
            ? Padding(
                padding: const EdgeInsets.only(left: LokaSpacing.md),
                child: Center(
                  child: Material(
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : null,
        leadingWidth: canPop ? 56 : null,
        title: Text(
          cafe.district,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: LokaSpacing.md),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(LokaRadii.pill),
                ),
                child: Text(
                  'Skor WFC ${cafe.wfcScore}/100',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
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
          LokaSpacing.xs,
          LokaSpacing.md,
          112,
        ),
        children: [
          // Eyebrow location label
          Text(
            '${cafe.city.toUpperCase()}  /  ${cafe.district.toUpperCase()}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),

          // Header: Name, Tagline, Address & Open Status Pill
          Text(
            cafe.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          if (cafe.tagline.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              cafe.tagline,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${cafe.address} · ${formatDistance(cafe.distanceMeters)}',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isOpen ? semantic.goodContainer : semantic.poorContainer,
                borderRadius: BorderRadius.circular(LokaRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOpen ? semantic.good : semantic.poor,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${isOpen ? 'Buka' : 'Tutup'} · ${formatOperatingHours(openTime: cafe.openTime, closeTime: cafe.closeTime, is24Hours: cafe.is24Hours)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isOpen ? semantic.good : semantic.poor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: LokaSpacing.md),

          // Categorized Workspace Photos
          WorkspaceGallery(cafe: cafe),

          const SizedBox(height: LokaSpacing.md),

          // Objective WFC Telemetry & Musholla/Facilities
          WfcTelemetrySection(cafe: cafe),

          const SizedBox(height: LokaSpacing.md),

          // ML Insights: WFC class, cluster archetype & hourly best-time prediction
          CafeMlInsightsCard(cafe: cafe),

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
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LokaSpacing.md,
              LokaSpacing.sm,
              LokaSpacing.md,
              LokaSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          showSaveToCollectionSheet(context, ref, cafe),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.primary,
                        side: BorderSide(
                          color: isSaved
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(
                        isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 20,
                      ),
                      label: Text(isSaved ? 'Tersimpan' : 'Simpan'),
                    ),
                  ),
                ),
                const SizedBox(width: LokaSpacing.sm),
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () => _openInAppRoute(context),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.near_me_outlined, size: 19),
                      label: const Text('Buka Rute'),
                    ),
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (averageRating != null) ...[
                            const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: _starColor,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              averageRating != null
                                  ? '${averageRating.toStringAsFixed(1)}/5 · ${reviews.length} penilaian'
                                  : 'Belum ada penilaian',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => GoRouter.maybeOf(context)?.go(
                    '/contribute?cafeId=${cafe.id}',
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(LokaRadii.pill),
                    ),
                  ),
                  icon: const Icon(Icons.star_rounded, size: 16),
                  label: const Text('Beri Rating'),
                ),
              ],
            ),
            if (reviews.isNotEmpty) ...[
              const SizedBox(height: LokaSpacing.md),
              ...reviews.take(3).toList().asMap().entries.map((entry) {
                final idx = entry.key;
                final review = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (idx > 0) ...[
                      const SizedBox(height: LokaSpacing.sm),
                      Divider(
                        height: 1,
                        color: theme.colorScheme.outlineVariant,
                      ),
                      const SizedBox(height: LokaSpacing.sm),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            review.reviewerName,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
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
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          review.reviewText!,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    if (review.photoCategory != null &&
                        review.photoCategory!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(LokaRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 12,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  review.photoCategory!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (review.photoUrl != null &&
                        review.photoUrl!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 144,
                            height: 96,
                            child: Image.network(
                              review.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => ColoredBox(
                                color: theme.colorScheme.surfaceContainer,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 24,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
