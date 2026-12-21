import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class CollectionDetailScreen extends ConsumerWidget {
  const CollectionDetailScreen({super.key, required this.collectionId});

  final String collectionId;

  Future<void> _removeCafe(
    BuildContext context,
    WidgetRef ref,
    CafeSpot cafe,
  ) async {
    try {
      await ref
          .read(collectionsRepositoryProvider)
          .removeCafeFromCollection(
            collectionId: collectionId,
            cafeId: cafe.id,
          );
      ref.invalidate(userCollectionsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${cafe.name}" dihapus dari koleksi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus spot: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final collectionsAsync = ref.watch(userCollectionsProvider);
    final cafesAsync = ref.watch(allSemarangCafesProvider);

    final collections = collectionsAsync.valueOrNull;
    SpotCollection? collection;
    if (collections != null) {
      for (final col in collections) {
        if (col.id == collectionId) {
          collection = col;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(collection?.title ?? 'Detail Koleksi')),
      body: collectionsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(LokaSpacing.md),
          child: Column(
            children: [
              SkeletonBox(height: 88),
              SizedBox(height: LokaSpacing.sm),
              SkeletonBox(height: 88),
            ],
          ),
        ),
        error: (e, _) => Center(child: Text('Gagal memuat koleksi: $e')),
        data: (_) {
          if (collection == null) {
            return const Center(child: Text('Koleksi tidak ditemukan.'));
          }

          if (collection.cafeIds.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_border_rounded,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                    Text(
                      'Belum ada spot tersimpan',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Buka detail kafe lalu tekan tombol Simpan untuk memasukkannya ke "${collection.title}".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: LokaSpacing.md),
                    FilledButton.icon(
                      onPressed: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.go('/explore');
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.explore_rounded),
                      label: const Text('Jelajahi Spot Semarang'),
                    ),
                  ],
                ),
              ),
            );
          }

          final activeCollection = collection;
          return cafesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(LokaSpacing.md),
              child: Column(
                children: [
                  SkeletonBox(height: 88),
                  SizedBox(height: LokaSpacing.sm),
                  SkeletonBox(height: 88),
                ],
              ),
            ),
            error: (e, _) => Center(child: Text('Gagal memuat kafe: $e')),
            data: (cafes) {
              final cafeMap = {for (final c in cafes) c.id: c};
              final savedCafes = activeCollection.cafeIds
                  .map((id) => cafeMap[id])
                  .whereType<CafeSpot>()
                  .toList();

              if (savedCafes.isEmpty) {
                return const Center(
                  child: Text('Data kafe dalam koleksi ini tidak ditemukan.'),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(LokaSpacing.md),
                itemCount: savedCafes.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: LokaSpacing.sm),
                itemBuilder: (context, index) {
                  final cafe = savedCafes[index];
                  final hasPhoto = cafe.coverPhotoUrl.trim().isNotEmpty;
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => GoRouter.maybeOf(context)?.push(
                        '/cafe/${cafe.id}',
                        extra: cafe,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(LokaSpacing.sm),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(LokaRadii.md),
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: hasPhoto
                                    ? Image.network(
                                        cafe.coverPhotoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _CafeThumbPlaceholder(theme: theme),
                                      )
                                    : _CafeThumbPlaceholder(theme: theme),
                              ),
                            ),
                            const SizedBox(width: LokaSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cafe.name,
                                    style: theme.textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${cafe.district} · ${formatDistance(cafe.distanceMeters)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    formatOperatingHours(
                                      openTime: cafe.openTime,
                                      closeTime: cafe.closeTime,
                                      is24Hours: cafe.is24Hours,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus dari koleksi',
                              onPressed: () => _removeCafe(context, ref, cafe),
                              icon: const Icon(Icons.bookmark_remove_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _CafeThumbPlaceholder extends StatelessWidget {
  const _CafeThumbPlaceholder({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.local_cafe_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
