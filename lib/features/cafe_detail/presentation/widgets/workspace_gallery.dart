import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/cafe_photo_resolver.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/cafe_photo_view.dart';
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
    final remotePhotos = validPhotos.isNotEmpty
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
    final localAssetPath = widget.cafe.localAssetPhotoPath;
    final allPhotos = remotePhotos.isNotEmpty
        ? remotePhotos
        : (localAssetPath != null
              ? [
                  CafePhoto(
                    id: 'local-cover',
                    url: '',
                    category: PhotoCategory.ambience,
                    caption: widget.cafe.tagline.trim().isNotEmpty
                        ? widget.cafe.tagline
                        : null,
                  ),
                ]
              : const <CafePhoto>[]);

    if (allPhotos.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 112,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.65),
                    theme.colorScheme.surfaceContainer,
                  ],
                ),
              ),
              child: Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 26,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LokaSpacing.md,
                vertical: 12,
              ),
              child: Text(
                'Belum ada foto lokasi',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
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
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 188,
            child: visiblePhotos.length == 1
                ? _PhotoTile(
                    photo: visiblePhotos.first,
                    cafeSlug: widget.cafe.slug,
                    cafeName: widget.cafe.name,
                    theme: theme,
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(8),
                    itemCount: visiblePhotos.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: LokaSpacing.xs),
                    itemBuilder: (context, index) {
                      return SizedBox(
                        width: 268,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: _PhotoTile(
                            photo: visiblePhotos[index],
                            cafeSlug: widget.cafe.slug,
                            cafeName: widget.cafe.name,
                            theme: theme,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.cafeSlug,
    required this.cafeName,
    required this.theme,
  });

  final CafePhoto photo;
  final String cafeSlug;
  final String cafeName;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CafePhotoView(
          photoUrl: photo.url,
          cafeSlug: cafeSlug,
          cafeName: cafeName,
          placeholder: Container(
            color: theme.colorScheme.surfaceContainer,
            child: Icon(
              Icons.photo_outlined,
              size: 32,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xCC0D2E2A),
              borderRadius: BorderRadius.circular(LokaRadii.pill),
            ),
            child: Text(
              photo.category.label,
              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white),
            ),
          ),
        ),
        if (photo.caption != null && photo.caption!.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC0D2E2A)],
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
                        'Laporan Kondisi Terbaru',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cafe.verifiedCount} verifikasi komunitas · update ${formatRelativeTime(cafe.lastVerifiedAt)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (onContribute != null) ...[
                  const SizedBox(width: LokaSpacing.xs),
                  TextButton.icon(
                    onPressed: onContribute,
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
                    icon: const Icon(Icons.speed_rounded, size: 16),
                    label: const Text('Speedtest'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: LokaSpacing.md),
            if (cafe.recentReports.isEmpty)
              Text(
                'Belum ada laporan terbaru.',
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
                      Divider(
                        height: 1,
                        color: theme.colorScheme.outlineVariant,
                      ),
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
