import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/wfc_metric_pill.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class WorkspaceGallery extends StatefulWidget {
  const WorkspaceGallery({super.key, required this.cafe});

  final CafeSpot cafe;

  @override
  State<WorkspaceGallery> createState() => _WorkspaceGalleryState();
}

class _WorkspaceGalleryState extends State<WorkspaceGallery> {
  PhotoCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validPhotos = widget.cafe.photos
        .where((p) => p.url.trim().isNotEmpty)
        .toList();
    final allPhotos = validPhotos.isNotEmpty
        ? validPhotos
        : (widget.cafe.coverPhotoUrl.trim().isNotEmpty
              ? [
                  CafePhoto(
                    id: 'cover',
                    url: widget.cafe.coverPhotoUrl,
                    category: PhotoCategory.workspace,
                    caption: widget.cafe.tagline,
                  ),
                ]
              : const <CafePhoto>[]);

    if (allPhotos.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(LokaSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(LokaRadii.lg),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(LokaRadii.sm),
              ),
              child: Icon(
                Icons.photo_camera_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: LokaSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Belum ada foto lokasi',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Foto suasana, meja kerja, & colokan akan tersedia lewat kontribusi komunitas.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final categories = allPhotos.map((p) => p.category).toSet().toList();
    final visiblePhotos = _selectedCategory == null
        ? allPhotos
        : allPhotos.where((p) => p.category == _selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (categories.length > 1)
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('Semua Foto'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                ...categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(cat.label),
                      selected: _selectedCategory == cat,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (categories.length > 1) const SizedBox(height: LokaSpacing.sm),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: visiblePhotos.length,
            separatorBuilder: (_, _) => const SizedBox(width: LokaSpacing.sm),
            itemBuilder: (context, index) {
              final photo = visiblePhotos[index];
              return SizedBox(
                width: 264,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(LokaRadii.lg),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        photo.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: theme.colorScheme.surfaceContainer,
                          child: Icon(
                            Icons.photo_outlined,
                            size: 32,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC0D1217),
                            borderRadius: BorderRadius.circular(LokaRadii.pill),
                          ),
                          child: Text(
                            photo.category.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (photo.caption != null && photo.caption!.isNotEmpty)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xCC0D1217)],
                              ),
                            ),
                            child: Text(
                              photo.caption!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class CommunitySignalsList extends StatelessWidget {
  const CommunitySignalsList({super.key, required this.cafe, this.onContribute});

  final CafeSpot cafe;
  final VoidCallback? onContribute;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                        'Laporan Kondisi Terbaru',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${cafe.verifiedCount} verifikasi komunitas · update ${formatRelativeTime(cafe.lastVerifiedAt)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (onContribute != null)
                  TextButton.icon(
                    onPressed: onContribute,
                    icon: const Icon(Icons.speed_rounded, size: 16),
                    label: const Text('Speedtest'),
                  ),
              ],
            ),
            const SizedBox(height: LokaSpacing.md),
            if (cafe.recentReports.isEmpty)
              Text(
                'Belum ada laporan terbaru. Jalankan Speedtest untuk jadi kontributor pertama!',
                style: theme.textTheme.bodySmall,
              )
            else
              ...cafe.recentReports.asMap().entries.map((entry) {
                final index = entry.key;
                final report = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (index > 0) ...[
                      const SizedBox(height: LokaSpacing.sm),
                      const Divider(),
                      const SizedBox(height: LokaSpacing.sm),
                    ],
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            report.reporterName.isNotEmpty
                                ? report.reporterName[0].toUpperCase()
                                : 'W',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            report.reporterName,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        Text(
                          formatRelativeTime(report.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (report.wifiDownMbps != null)
                          WfcMetricPill(
                            icon: Icons.wifi_rounded,
                            label: formatMbps(report.wifiDownMbps!),
                            tone: wifiTone(report.wifiDownMbps!),
                            compact: true,
                          ),
                        if (report.outletAvailability != null)
                          WfcMetricPill(
                            icon: Icons.power_rounded,
                            label: 'Colokan ${report.outletAvailability!.label}',
                            tone: outletTone(report.outletAvailability!),
                            compact: true,
                          ),
                        if (report.noiseLevel != null)
                          WfcMetricPill(
                            icon: Icons.graphic_eq_rounded,
                            label: report.noiseLevel!.label,
                            tone: noiseTone(report.noiseLevel!),
                            compact: true,
                          ),
                      ],
                    ),
                    if (report.note != null && report.note!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(report.note!, style: theme.textTheme.bodyMedium),
                    ],
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }
}
