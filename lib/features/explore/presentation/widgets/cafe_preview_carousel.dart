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
      height: 208,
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHighlighted
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: isHighlighted ? 1.4 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E0D2E2A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 62,
                        height: 62,
                        child: cafe.coverPhotoUrl.trim().isNotEmpty
                            ? Image.network(
                                cafe.coverPhotoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _CardThumbPlaceholder(theme: theme),
                              )
                            : _CardThumbPlaceholder(theme: theme),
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
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    LokaRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  'WFC ${cafe.wfcScore}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${cafe.district} · ${formatDistance(cafe.distanceMeters)} · Mulai ${formatIdrCompact(cafe.minMenuPriceIdr)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 3),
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
                                    fontWeight: FontWeight.w600,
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
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: CafeQuickMetricsRow(cafe: cafe),
                ),
                const Spacer(),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                const SizedBox(height: 8),
                Row(
                  children: [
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
                    const SizedBox(width: LokaSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Detail',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardThumbPlaceholder extends StatelessWidget {
  const _CardThumbPlaceholder({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.colorScheme.surfaceContainer,
      child: Icon(
        Icons.local_cafe_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
