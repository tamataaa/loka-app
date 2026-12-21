import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'cafe_preview_carousel.dart';

class CafeListView extends StatelessWidget {
  const CafeListView({
    super.key,
    required this.cafes,
    required this.onOpenDetail,
    required this.onResetFilters,
  });

  final List<CafeSpot> cafes;
  final ValueChanged<CafeSpot> onOpenDetail;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (cafes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(LokaSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.filter_alt_off_rounded,
                size: 44,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: LokaSpacing.sm),
              Text(
                'Tidak ada spot yang cocok',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LokaSpacing.xs),
              Text(
                'Ubah atau reset filter untuk melihat spot lainnya.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: LokaSpacing.md),
              FilledButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset Semua Filter'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        LokaSpacing.md,
        LokaSpacing.xs,
        LokaSpacing.md,
        MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
      ),
      itemCount: cafes.length,
      separatorBuilder: (_, _) => const SizedBox(height: LokaSpacing.sm),
      itemBuilder: (context, index) {
        final cafe = cafes[index];
        return SizedBox(
          height: 198,
          child: CafeSummaryCard(cafe: cafe, onTap: () => onOpenDetail(cafe)),
        );
      },
    );
  }
}
