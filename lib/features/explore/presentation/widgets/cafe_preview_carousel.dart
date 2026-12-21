import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/wfc_metric_pill.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class CafePreviewCarousel extends StatelessWidget {
  const CafePreviewCarousel({
    super.key,
    required this.pageController,
    required this.cafes,
    required this.selectedCafeId,
    required this.onPageChanged,
    required this.onOpenDetail,
  });

  final PageController pageController;
  final List<CafeSpot> cafes;
  final String? selectedCafeId;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<CafeSpot> onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: PageView.builder(
        controller: pageController,
        itemCount: cafes.length,
        onPageChanged: onPageChanged,
        itemBuilder: (context, index) {
          final cafe = cafes[index];
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: LokaSpacing.xs,
            ),
            child: CafeSummaryCard(
              cafe: cafe,
              isHighlighted: cafe.id == selectedCafeId,
              onTap: () => onOpenDetail(cafe),
            ),
          );
        },
      ),
    );
  }
}

class CafeSummaryCard extends StatelessWidget {
  const CafeSummaryCard({
    super.key,
    required this.cafe,
    required this.onTap,
    this.isHighlighted = false,
  });

  final CafeSpot cafe;
  final VoidCallback onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final isOpen = isCafeOpenAt(
      openTime: cafe.openTime,
      closeTime: cafe.closeTime,
      is24Hours: cafe.is24Hours,
    );

    return Material(
      color: theme.colorScheme.surface,
      elevation: isHighlighted ? 3 : 1,
      shadowColor: const Color(0x22000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LokaRadii.lg),
        side: BorderSide(
          color: isHighlighted
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: isHighlighted ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(LokaSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(LokaRadii.sm),
                    child: SizedBox(
                      width: 68,
                      height: 68,
                      child: cafe.coverPhotoUrl.trim().isNotEmpty
                          ? Image.network(
                              cafe.coverPhotoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: theme.colorScheme.surfaceContainer,
                                child: Icon(
                                  Icons.local_cafe_rounded,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : Container(
                              color: theme.colorScheme.surfaceContainer,
                              child: Icon(
                                Icons.local_cafe_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: LokaSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cafe.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  LokaRadii.sm,
                                ),
                              ),
                              child: Text(
                                'WFC ${cafe.wfcScore}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${cafe.district} · ${formatDistance(cafe.distanceMeters)} · Mulai ${formatIdrCompact(cafe.minMenuPriceIdr)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isOpen ? semantic.good : semantic.poor,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${isOpen ? 'Buka' : 'Tutup'} · ${formatOperatingHours(openTime: cafe.openTime, closeTime: cafe.closeTime, is24Hours: cafe.is24Hours)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isOpen
                                      ? semantic.good
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LokaSpacing.sm),
              CafeQuickMetricsRow(cafe: cafe),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${cafe.verifiedCount} cek komunitas · ${formatRelativeTime(cafe.lastVerifiedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    'Detail',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
