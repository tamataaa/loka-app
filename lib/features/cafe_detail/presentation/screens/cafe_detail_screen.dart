import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/peak_hours_chart.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/wfc_telemetry_section.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/workspace_gallery.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/explore_cafes_provider.dart';

class CafeDetailScreen extends ConsumerWidget {
  const CafeDetailScreen({
    super.key,
    required this.cafeId,
    this.initialCafe,
  });

  final String cafeId;
  final CafeSpot? initialCafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cafeAsync = ref.watch(cafeByIdProvider(cafeId));
    final cafe = cafeAsync.valueOrNull ?? initialCafe;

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

    return _CafeDetailBody(cafe: cafe);
  }
}

class _CafeDetailBody extends StatelessWidget {
  const _CafeDetailBody({required this.cafe});

  final CafeSpot cafe;

  Future<void> _openRoute(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${cafe.latitude},${cafe.longitude}',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka aplikasi peta eksternal.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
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
          const SizedBox(height: 4),
          Text(
            cafe.tagline,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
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

          // Peak Hours Interactive Chart
          PeakHoursChart(cafe: cafe),

          const SizedBox(height: LokaSpacing.md),

          // Community Verification Reports
          CommunitySignalsList(cafe: cafe),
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
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Koleksi Spot (Bookmarks) akan aktif pada Tahap 2.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan'),
                ),
              ),
              const SizedBox(width: LokaSpacing.sm),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _openRoute(context),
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
