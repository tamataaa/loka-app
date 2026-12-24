import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/ml/cafe_photo_classifier.dart';
import 'package:loka/core/ml/loka_ml_api_service.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/data/review_photo_picker_service.dart';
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
  bool _isUploadingPhoto = false;
  bool _isClassifyingPhoto = false;
  PickedReviewPhoto? _pickedPhoto;
  String? _existingPhotoUrl;
  CafePhotoClassification? _photoClassification;
  String? _selectedPhotoCategory;
  Timer? _sentimentDebounce;
  MlSentimentResult? _sentimentResult;
  bool _isAnalyzingSentiment = false;
  int _sentimentRequestSeq = 0;
  String? _prefilledForKey;

  static const _starColor = Color(0xFFD98A1F);
  static const _starOutlineColor = Color(0xFF9C6615);
  static const _starBgLight = Color(0xFFFFF5E6);
  static const _starSelectedBgLight = Color(0xFFFDECC8);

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
    _sentimentDebounce?.cancel();
    _reviewController.dispose();
    super.dispose();
  }

  void _onReviewTextChanged(String text) {
    _sentimentDebounce?.cancel();
    final trimmed = text.trim();
    if (trimmed.length < 10) {
      if (_sentimentResult != null || _isAnalyzingSentiment) {
        setState(() {
          _sentimentResult = null;
          _isAnalyzingSentiment = false;
        });
      }
      return;
    }

    final reqSeq = ++_sentimentRequestSeq;
    _sentimentDebounce = Timer(const Duration(milliseconds: 600), () async {
      if (!mounted || reqSeq != _sentimentRequestSeq) return;
      setState(() => _isAnalyzingSentiment = true);
      final result = await ref
          .read(lokaMlApiServiceProvider)
          .predictSentiment(trimmed);
      if (!mounted || reqSeq != _sentimentRequestSeq) return;
      setState(() {
        _sentimentResult = result;
        _isAnalyzingSentiment = false;
      });
    });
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
    final key =
        '$cafeId|${existing?.id ?? 'none'}|${existing?.updatedAt.microsecondsSinceEpoch ?? 0}';
    if (_prefilledForKey == key) return;
    _prefilledForKey = key;
    if (existing != null) {
      _selectedRating = existing.rating;
      _reviewController.text = existing.reviewText ?? '';
      _existingPhotoUrl = existing.photoUrl;
      _selectedPhotoCategory = existing.photoCategory;
      _photoClassification = null;
      _isClassifyingPhoto = false;
      _pickedPhoto = null;
      _sentimentDebounce?.cancel();
      _sentimentResult = null;
      _isAnalyzingSentiment = false;
    } else {
      _selectedRating = 0;
      _reviewController.clear();
      _existingPhotoUrl = null;
      _selectedPhotoCategory = null;
      _photoClassification = null;
      _isClassifyingPhoto = false;
      _pickedPhoto = null;
      _sentimentDebounce?.cancel();
      _sentimentResult = null;
      _isAnalyzingSentiment = false;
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
        _applyExistingReviewIfAny(
          cafeId: selected.id,
          userReviews: userReviews,
        );
      });
    }
  }

  Future<void> _showPhotoSourceSheet() async {
    if (_isSubmitting) return;
    final selected = await showModalBottomSheet<ReviewPhotoSource>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LokaSpacing.md,
              0,
              LokaSpacing.md,
              LokaSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tambah Foto Suasana Kafe',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: LokaSpacing.xs),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: const Text('Ambil dari Kamera'),
                  subtitle: const Text('Foto langsung kondisi kafe saat ini'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ReviewPhotoSource.camera),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: const Text('Pilih dari Galeri'),
                  subtitle: const Text('Gunakan foto yang sudah tersimpan'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ReviewPhotoSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      await _handlePickPhoto(selected);
    }
  }

  Future<void> _handlePickPhoto(ReviewPhotoSource source) async {
    final picker = ref.read(reviewPhotoPickerServiceProvider);
    final label = source == ReviewPhotoSource.camera ? 'kamera' : 'galeri';
    final permission = await picker.requestPermission(source);

    if (!mounted) return;
    if (permission == MediaPermissionResult.denied) {
      _showSnack(
        'Izin $label diperlukan untuk menambahkan foto suasana kafe.',
      );
      return;
    }

    if (permission == MediaPermissionResult.permanentlyDenied) {
      final shouldOpen = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Izin ${label[0].toUpperCase()}${label.substring(1)} Diperlukan'),
          content: Text(
            'Akses $label ditolak permanen. Aktifkan izin melalui Pengaturan agar kamu bisa mengunggah foto suasana kafe.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
      if (shouldOpen == true) {
        await picker.openSettings();
      }
      return;
    }

    try {
      final picked = await picker.pickPhoto(source);
      if (picked != null && mounted) {
        setState(() {
          _pickedPhoto = picked;
          _existingPhotoUrl = null;
          _photoClassification = null;
          _selectedPhotoCategory = null;
          _isClassifyingPhoto =
              picked.localPath != null && picked.localPath!.isNotEmpty;
        });
        if (picked.localPath != null && picked.localPath!.isNotEmpty) {
          unawaited(_classifyPickedPhoto(picked));
        }
      }
    } catch (e) {
      _showSnack('Gagal mengambil foto: $e', isError: true);
    }
  }

  Future<void> _classifyPickedPhoto(PickedReviewPhoto picked) async {
    final path = picked.localPath;
    if (path == null || path.isEmpty) return;
    try {
      final result = await ref
          .read(cafePhotoClassifierProvider)
          .classifyFile(path);
      if (!mounted || _pickedPhoto != picked) return;
      setState(() {
        _photoClassification = result;
        _selectedPhotoCategory = result.category;
        _isClassifyingPhoto = false;
      });
    } catch (_) {
      if (!mounted || _pickedPhoto != picked) return;
      setState(() => _isClassifyingPhoto = false);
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
      final repo = ref.read(cafeReviewRepositoryProvider);
      String? photoUrl = _existingPhotoUrl;

      if (_pickedPhoto != null) {
        setState(() => _isUploadingPhoto = true);
        photoUrl = await repo.uploadReviewPhoto(
          userId: user.id,
          cafeId: targetCafeId,
          bytes: _pickedPhoto!.bytes,
        );
        if (mounted) {
          setState(() => _isUploadingPhoto = false);
        }
      }

      final finalPhotoCategory = (photoUrl != null && photoUrl.isNotEmpty)
          ? _selectedPhotoCategory
          : null;

      await repo.upsertReview(
        user: user,
        cafeId: targetCafeId,
        rating: _selectedRating,
        reviewText: _reviewController.text,
        photoUrl: photoUrl,
        photoCategory: finalPhotoCategory,
      );
      ref.invalidate(userReviewsProvider);
      ref.invalidate(cafeReviewsProvider(targetCafeId));
      _prefilledForKey = null;

      if (!mounted) return;
      setState(() {
        _pickedPhoto = null;
        _existingPhotoUrl = photoUrl;
        _selectedPhotoCategory = finalPhotoCategory;
        _photoClassification = null;
      });
      _showSnack(
        isEditing
            ? 'Penilaian berhasil diperbarui!'
            : 'Terima kasih! Penilaian kunjunganmu tersimpan.',
      );
    } catch (e) {
      _showSnack('Gagal menyimpan penilaian: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
          _isSubmitting = false;
        });
      }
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

  RoundedRectangleBorder _cardShape(ThemeData theme) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final isDark = theme.brightness == Brightness.dark;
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

    final starTileBg = isDark ? const Color(0xFF2B2418) : _starBgLight;
    final starTileSelectedBg =
        isDark ? const Color(0xFF42341A) : _starSelectedBgLight;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            LokaSpacing.md,
            LokaSpacing.md,
            LokaSpacing.md,
            MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
          ),
          children: [
            Text(
              'Kontribusi & Rating',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: LokaSpacing.md),

            if (user == null) ...[
              Card(
                color: theme.colorScheme.secondaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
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
                          'Masuk untuk menyimpan penilaian.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            GoRouter.maybeOf(context)?.go('/profile'),
                        child: const Text('Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: LokaSpacing.md),
            ],

            // 1. Cafe Picker
            Text(
              'Pilih Kafe yang Dikunjungi',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: LokaSpacing.xs),
            Card(
              shape: _cardShape(theme),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: cafes.isEmpty
                    ? null
                    : () => _openCafePicker(cafes, userReviews),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LokaSpacing.md,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.local_cafe_rounded,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedCafe?.name ??
                                  (cafesAsync.isLoading
                                      ? 'Memuat daftar kafe...'
                                      : 'Pilih lokasi kafe'),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              selectedCafe?.district ?? 'Pilih kafe',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.search_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: LokaSpacing.md),

            // 2. Rating & Review Form
            Card(
              shape: _cardShape(theme),
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing
                          ? 'Perbarui Penilaian Kunjungan'
                          : 'Beri Penilaian Kunjungan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                    Row(
                      children: List.generate(5, (index) {
                        final star = index + 1;
                        final active = star <= _selectedRating;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: index == 0 ? 0 : 4,
                              right: index == 4 ? 0 : 4,
                            ),
                            child: Tooltip(
                              message: '$star bintang',
                              child: Material(
                                color: active ? starTileSelectedBg : starTileBg,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _isSubmitting
                                      ? null
                                      : () => setState(
                                          () => _selectedRating = star,
                                        ),
                                  child: SizedBox(
                                    height: 52,
                                    child: Icon(
                                      active
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 26,
                                      color: active
                                          ? _starColor
                                          : (isDark
                                                ? const Color(0xFFD6A85E)
                                                : _starOutlineColor),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    Text(
                      _selectedRating > 0
                          ? '$_selectedRating/5 · ${_ratingLabels[_selectedRating]}'
                          : 'Ketuk bintang',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _selectedRating > 0
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: _selectedRating > 0
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.md),
                    TextField(
                      controller: _reviewController,
                      maxLines: 3,
                      onChanged: _onReviewTextChanged,
                      decoration: InputDecoration(
                        labelText: 'Ulasan kunjungan (opsional)',
                        hintText: 'Tulis ulasan singkat...',
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerLow,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    if (_isAnalyzingSentiment) ...[
                      const SizedBox(height: LokaSpacing.xs),
                      Row(
                        children: [
                          SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Menganalisis sentimen...',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ] else if (_sentimentResult != null) ...[
                      const SizedBox(height: LokaSpacing.xs),
                      Builder(
                        builder: (context) {
                          final sent = _sentimentResult!;
                          final (Color fg, Color bg, IconData icon) =
                              switch (sent.sentiment) {
                                'Positif' => (
                                  semantic.good,
                                  semantic.goodContainer,
                                  Icons.sentiment_satisfied_alt_rounded,
                                ),
                                'Negatif' => (
                                  semantic.poor,
                                  semantic.poorContainer,
                                  Icons.sentiment_dissatisfied_rounded,
                                ),
                                _ => (
                                  theme.colorScheme.onSurfaceVariant,
                                  theme.colorScheme.surfaceContainer,
                                  Icons.sentiment_neutral_rounded,
                                ),
                              };
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(
                                LokaRadii.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 15, color: fg),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Sentimen Ulasan: ${sent.sentiment} (${sent.confidencePercent}%)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: LokaSpacing.md),
                    Text(
                      'Foto Suasana Kafe (opsional)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    if (_pickedPhoto != null ||
                        (_existingPhotoUrl != null &&
                            _existingPhotoUrl!.isNotEmpty))
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: double.infinity,
                          height: 168,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_pickedPhoto != null)
                                Image.memory(
                                  _pickedPhoto!.bytes,
                                  fit: BoxFit.cover,
                                )
                              else
                                Image.network(
                                  _existingPhotoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => ColoredBox(
                                    color: theme.colorScheme.surfaceContainer,
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 32,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Tooltip(
                                  message: 'Hapus foto',
                                  child: Material(
                                    color: const Color(0xCC0D2E2A),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: _isSubmitting
                                          ? null
                                          : () => setState(() {
                                              _pickedPhoto = null;
                                              _existingPhotoUrl = null;
                                              _photoClassification = null;
                                              _selectedPhotoCategory = null;
                                              _isClassifyingPhoto = false;
                                            }),
                                      child: const SizedBox(
                                        width: 32,
                                        height: 32,
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      _DashedPhotoBox(
                        onTap: _isSubmitting ? null : _showPhotoSourceSheet,
                      ),
                    if (_pickedPhoto != null ||
                        (_existingPhotoUrl != null &&
                            _existingPhotoUrl!.isNotEmpty)) ...[
                      if (_isClassifyingPhoto) ...[
                        const SizedBox(height: LokaSpacing.xs),
                        Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Menganalisis foto...',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        if (_photoClassification != null) ...[
                          const SizedBox(height: LokaSpacing.xs),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _photoClassification!.confidence > 0
                                        ? '✨ Kategori Otomatis: ${_photoClassification!.category} (${_photoClassification!.confidencePercent}%)'
                                        : '✨ Kategori Otomatis: ${_photoClassification!.category}',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!_photoClassification!.isRelevant) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.moderateContainer,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: semantic.moderate.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 16,
                                    color: semantic.moderate,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Foto mungkin kurang sesuai dengan suasana kafe. Pastikan foto menampilkan area kafe atau menu.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? theme.colorScheme.onSurface
                                                : semantic.moderate,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: LokaSpacing.xs),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: CafePhotoCategories.all.map((category) {
                            final isSelected =
                                _selectedPhotoCategory == category;
                            return ChoiceChip(
                              label: Text(category),
                              selected: isSelected,
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              selectedColor: theme.colorScheme.primaryContainer,
                              backgroundColor: theme.colorScheme.surface,
                              side: BorderSide(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.outlineVariant,
                              ),
                              labelStyle: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              onSelected: _isSubmitting
                                  ? null
                                  : (_) => setState(
                                      () => _selectedPhotoCategory = category,
                                    ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                    const SizedBox(height: LokaSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : () => _submitReview(
                                cafes,
                                fallbackCafeId: selectedCafe?.id,
                                isEditing: isEditing,
                              ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.star_outline_rounded, size: 20),
                        label: Text(
                          _isUploadingPhoto
                              ? 'Mengunggah foto...'
                              : (isEditing
                                    ? 'Perbarui Penilaian'
                                    : 'Kirim Penilaian'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: LokaSpacing.md),

            // 3. User's Rating History (cohesive single card)
            Card(
              shape: _cardShape(theme),
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Penilaian Saya',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    if (user == null)
                      Text(
                        'Masuk untuk melihat riwayat penilaian.',
                        style: theme.textTheme.bodySmall,
                      )
                    else if (userReviewsAsync.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: LokaSpacing.md),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (userReviews.isEmpty)
                      Text(
                        'Belum ada penilaian.',
                        style: theme.textTheme.bodySmall,
                      )
                    else
                      ...userReviews.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final review = entry.value;
                        final cafe = cafeMap[review.cafeId];
                        final cafeName = cafe?.name ?? 'Kafe Semarang';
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
                            ] else
                              const SizedBox(height: LokaSpacing.xs),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cafeName,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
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
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus penilaian',
                                  onPressed: () =>
                                      _deleteReview(review, cafeName),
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
                            if (review.photoCategory != null &&
                                review.photoCategory!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer
                                      .withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(
                                    LokaRadii.pill,
                                  ),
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
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (review.photoUrl != null &&
                                review.photoUrl!.isNotEmpty) ...[
                              const SizedBox(height: LokaSpacing.xs),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 168,
                                  height: 112,
                                  child: Image.network(
                                    review.photoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => ColoredBox(
                                      color: theme.colorScheme.surfaceContainer,
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        size: 24,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedPhotoBox extends StatelessWidget {
  const _DashedPhotoBox({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: theme.colorScheme.outline,
        radius: 14,
      ),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: double.infinity,
            height: 92,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  'Tambah foto dari Kamera / Galeri',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
