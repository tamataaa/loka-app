import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/domain/cafe_review.dart';
import 'package:loka/features/contribute/presentation/widgets/cafe_picker_sheet.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class ContributeScreen extends ConsumerStatefulWidget {
  const ContributeScreen({super.key, this.initialCafeId});

  final String? initialCafeId;

  @override
  ConsumerState<ContributeScreen> createState() => _ContributeScreenState();
}

class _ContributeScreenState extends ConsumerState<ContributeScreen> {
  final _reviewController = TextEditingController();

  String? _selectedCafeId;
  int _selectedRating = 0;
  bool _isSubmitting = false;
  String? _prefilledForKey;

  static const _starColor = Color(0xFFF59E0B);

  static const _ratingLabels = <int, String>{
    1: 'Kurang',
    2: 'Biasa',
    3: 'Lumayan',
    4: 'Nyaman',
    5: 'Sangat Direkomendasikan',
  };

  @override
  void initState() {
    super.initState();
    _selectedCafeId = widget.initialCafeId;
  }

  @override
  void didUpdateWidget(covariant ContributeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCafeId != null &&
        widget.initialCafeId != oldWidget.initialCafeId) {
      setState(() {
        _selectedCafeId = widget.initialCafeId;
        _prefilledForKey = null;
      });
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? theme.colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _applyExistingReviewIfAny({
    required String? cafeId,
    required List<CafeReview> userReviews,
  }) {
    if (cafeId == null) return;
    final existing = _findReviewForCafe(userReviews, cafeId);
    final key = '$cafeId|${existing?.id ?? 'none'}|${existing?.updatedAt.microsecondsSinceEpoch ?? 0}';
    if (_prefilledForKey == key) return;
    _prefilledForKey = key;
    if (existing != null) {
      _selectedRating = existing.rating;
      _reviewController.text = existing.reviewText ?? '';
    } else {
      _selectedRating = 0;
      _reviewController.clear();
    }
  }

  CafeReview? _findReviewForCafe(List<CafeReview> reviews, String cafeId) {
    for (final r in reviews) {
      if (r.cafeId == cafeId) return r;
    }
    return null;
  }

  Future<void> _openCafePicker(
    List<CafeSpot> cafes,
    List<CafeReview> userReviews,
  ) async {
    final selected = await showCafePickerSheet(
      context,
      cafes: cafes,
      selectedCafeId: _selectedCafeId,
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedCafeId = selected.id;
        _prefilledForKey = null;
        _applyExistingReviewIfAny(cafeId: selected.id, userReviews: userReviews);
      });
    }
  }

  Future<void> _submitReview(
    List<CafeSpot> cafes, {
    String? fallbackCafeId,
    required bool isEditing,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showSnack(
        'Silakan masuk di menu Profil terlebih dahulu untuk memberi penilaian.',
      );
      GoRouter.maybeOf(context)?.go('/profile');
      return;
    }

    final targetCafeId = _selectedCafeId ?? fallbackCafeId;
    if (targetCafeId == null || !cafes.any((c) => c.id == targetCafeId)) {
      _showSnack('Pilih kafe yang dikunjungi terlebih dahulu.', isError: true);
      return;
    }

    if (_selectedRating < 1 || _selectedRating > 5) {
      _showSnack('Pilih rating bintang (1–5) terlebih dahulu.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(cafeReviewRepositoryProvider)
          .upsertReview(
            user: user,
            cafeId: targetCafeId,
            rating: _selectedRating,
            reviewText: _reviewController.text,
          );
      ref.invalidate(userReviewsProvider);
      ref.invalidate(cafeReviewsProvider(targetCafeId));
      _prefilledForKey = null;

      if (!mounted) return;
      _showSnack(
        isEditing
            ? 'Penilaian berhasil diperbarui!'
            : 'Terima kasih! Penilaian kunjunganmu tersimpan.',
      );
    } catch (e) {
      _showSnack('Gagal menyimpan penilaian: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deleteReview(CafeReview review, String cafeName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Penilaian?'),
        content: Text('Hapus rating dan ulasanmu untuk "$cafeName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await ref.read(cafeReviewRepositoryProvider).deleteReview(review.id);
      ref.invalidate(userReviewsProvider);
      ref.invalidate(cafeReviewsProvider(review.cafeId));
      _prefilledForKey = null;
      _showSnack('Penilaian untuk "$cafeName" dihapus.');
    } catch (e) {
      _showSnack('Gagal menghapus penilaian: $e', isError: true);
    }
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final cafesAsync = ref.watch(allSemarangCafesProvider);
    final cafes = cafesAsync.valueOrNull ?? const <CafeSpot>[];
    final userReviewsAsync = ref.watch(userReviewsProvider);
    final userReviews = userReviewsAsync.valueOrNull ?? const <CafeReview>[];
    final cafeMap = {for (final c in cafes) c.id: c};

    CafeSpot? selectedCafe;
    if (_selectedCafeId != null) {
      selectedCafe = cafeMap[_selectedCafeId];
    }
    if (selectedCafe == null && cafes.isNotEmpty && _selectedCafeId == null) {
      selectedCafe = cafes.first;
    }

    if (selectedCafe != null && user != null && userReviewsAsync.hasValue) {
      _applyExistingReviewIfAny(
        cafeId: selectedCafe.id,
        userReviews: userReviews,
      );
    }

    final existingForSelected = (selectedCafe != null && user != null)
        ? _findReviewForCafe(userReviews, selectedCafe.id)
        : null;
    final isEditing = existingForSelected != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Kontribusi & Rating')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LokaSpacing.md,
          LokaSpacing.sm,
          LokaSpacing.md,
          LokaSpacing.xl,
        ),
        children: [
          if (user == null) ...[
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LokaSpacing.md,
                  vertical: LokaSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: LokaSpacing.sm),
                    Expanded(
                      child: Text(
                        'Masuk di menu Profil untuk menyimpan rating kunjunganmu.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          GoRouter.maybeOf(context)?.go('/profile'),
                      child: const Text('Buka Profil'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: LokaSpacing.md),
          ],

          // 1. Cafe Picker
          Text('Pilih Kafe yang Dikunjungi', style: theme.textTheme.titleSmall),
          const SizedBox(height: LokaSpacing.xs),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.local_cafe_rounded,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                selectedCafe?.name ??
                    (cafesAsync.isLoading
                        ? 'Memuat daftar kafe...'
                        : 'Pilih lokasi kafe'),
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                selectedCafe?.district ??
                    'Tap untuk mencari kafe di Kota Semarang',
                style: theme.textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.search_rounded),
              onTap: cafes.isEmpty
                  ? null
                  : () => _openCafePicker(cafes, userReviews),
            ),
          ),

          const SizedBox(height: LokaSpacing.md),

          // 2. Rating & Review Form
          Card(
            child: Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEditing
                        ? 'Perbarui Penilaian Kunjungan'
                        : 'Beri Penilaian Kunjungan',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Nilai pengalaman kerjamu di kafe ini untuk membantu sesama warga WFC Semarang.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: LokaSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final star = index + 1;
                      final active = star <= _selectedRating;
                      return IconButton(
                        tooltip: '$star bintang',
                        iconSize: 36,
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(() => _selectedRating = star),
                        icon: Icon(
                          active
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: active
                              ? _starColor
                              : theme.colorScheme.outline,
                        ),
                      );
                    }),
                  ),
                  Center(
                    child: Text(
                      _selectedRating > 0
                          ? '$_selectedRating/5 · ${_ratingLabels[_selectedRating]}'
                          : 'Pilih 1 sampai 5 bintang',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: _selectedRating > 0
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: _selectedRating > 0
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  TextField(
                    controller: _reviewController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Ulasan kunjungan (opsional)',
                      hintText:
                          'Ceritakan pengalaman WFC, suasana, pelayanan, atau menu favoritmu...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitReview(
                              cafes,
                              fallbackCafeId: selectedCafe?.id,
                              isEditing: isEditing,
                            ),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.star_rounded),
                      label: Text(
                        isEditing ? 'Perbarui Penilaian' : 'Kirim Penilaian',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: LokaSpacing.lg),

          // 3. User's Rating History
          Text('Riwayat Penilaian Saya', style: theme.textTheme.titleMedium),
          const SizedBox(height: LokaSpacing.xs),
          if (user == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Text(
                  'Masuk ke akunmu di menu Profil untuk melihat dan mengelola riwayat penilaian kafe.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          else if (userReviewsAsync.isLoading)
            const Padding(
              padding: EdgeInsets.all(LokaSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (userReviews.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Text(
                  'Belum ada kafe yang kamu nilai. Pilih kafe di atas dan berikan rating pertamamu!',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          else
            ...userReviews.map((review) {
              final cafe = cafeMap[review.cafeId];
              final cafeName = cafe?.name ?? 'Kafe Semarang';
              return Padding(
                padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
                child: Card(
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
                                    cafeName,
                                    style: theme.textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      ...List.generate(
                                        5,
                                        (i) => Icon(
                                          i < review.rating
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 16,
                                          color: i < review.rating
                                              ? _starColor
                                              : theme.colorScheme.outline,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _formatDate(review.visitedAt),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit penilaian',
                              onPressed: () {
                                setState(() {
                                  _selectedCafeId = review.cafeId;
                                  _prefilledForKey = null;
                                  _applyExistingReviewIfAny(
                                    cafeId: review.cafeId,
                                    userReviews: userReviews,
                                  );
                                });
                              },
                              icon: const Icon(Icons.edit_outlined, size: 20),
                            ),
                            IconButton(
                              tooltip: 'Hapus penilaian',
                              onPressed: () => _deleteReview(review, cafeName),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        if (review.reviewText != null &&
                            review.reviewText!.isNotEmpty) ...[
                          const SizedBox(height: LokaSpacing.xs),
                          Text(
                            review.reviewText!,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
