import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/contribute/domain/cafe_review.dart';
import 'package:loka/features/explore/presentation/providers/cafe_repository_provider.dart';

abstract class CafeReviewRepository {
  Future<List<CafeReview>> fetchReviewsForCafe(String cafeId);

  Future<List<CafeReview>> fetchReviewsByUser(String userId);

  Future<String> uploadReviewPhoto({
    required String userId,
    required String cafeId,
    required Uint8List bytes,
  });

  Future<CafeReview> upsertReview({
    required LokaUser user,
    required String cafeId,
    required int rating,
    String? reviewText,
    String? photoUrl,
    String? photoCategory,
    DateTime? visitedAt,
  });

  Future<void> deleteReview(String reviewId);
}

class SupabaseCafeReviewRepository implements CafeReviewRepository {
  SupabaseCafeReviewRepository(this._client, this._authRepository);

  static const String reviewPhotosBucket = 'review-photos';

  final SupabaseClient _client;
  final AuthRepository _authRepository;

  bool _isMissingTableError(PostgrestException e) {
    return e.code == '42P01' || e.code == 'PGRST205';
  }

  String _formatDateOnly(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Future<List<CafeReview>> fetchReviewsForCafe(String cafeId) async {
    try {
      final response = await _client
          .from('cafe_reviews')
          .select()
          .eq('cafe_id', cafeId)
          .order('updated_at', ascending: false);

      return (response as List)
          .whereType<Map<String, dynamic>>()
          .map(CafeReview.fromJson)
          .toList();
    } on PostgrestException catch (e) {
      if (_isMissingTableError(e)) return const [];
      rethrow;
    }
  }

  @override
  Future<List<CafeReview>> fetchReviewsByUser(String userId) async {
    try {
      final response = await _client
          .from('cafe_reviews')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false);

      return (response as List)
          .whereType<Map<String, dynamic>>()
          .map(CafeReview.fromJson)
          .toList();
    } on PostgrestException catch (e) {
      if (_isMissingTableError(e)) return const [];
      rethrow;
    }
  }

  @override
  Future<String> uploadReviewPhoto({
    required String userId,
    required String cafeId,
    required Uint8List bytes,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$userId/${cafeId}_$timestamp.jpg';
    await _client.storage
        .from(reviewPhotosBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    return _client.storage.from(reviewPhotosBucket).getPublicUrl(path);
  }

  @override
  Future<CafeReview> upsertReview({
    required LokaUser user,
    required String cafeId,
    required int rating,
    String? reviewText,
    String? photoUrl,
    String? photoCategory,
    DateTime? visitedAt,
  }) async {
    await _authRepository.ensureProfileExists(user);
    final trimmedText = reviewText?.trim();
    final trimmedPhotoUrl = photoUrl?.trim();
    final trimmedPhotoCategory = photoCategory?.trim();
    final visitDate = visitedAt ?? DateTime.now();

    final row = await _client
        .from('cafe_reviews')
        .upsert(
          {
            'cafe_id': cafeId,
            'user_id': user.id,
            'reviewer_name': user.displayName,
            'rating': rating.clamp(1, 5),
            'review_text': (trimmedText != null && trimmedText.isNotEmpty)
                ? trimmedText
                : null,
            'photo_url': (trimmedPhotoUrl != null && trimmedPhotoUrl.isNotEmpty)
                ? trimmedPhotoUrl
                : null,
            'photo_category':
                (trimmedPhotoCategory != null &&
                    trimmedPhotoCategory.isNotEmpty)
                ? trimmedPhotoCategory
                : null,
            'visited_at': _formatDateOnly(visitDate),
          },
          onConflict: 'cafe_id,user_id',
        )
        .select()
        .single();

    return CafeReview.fromJson(row);
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    await _client.from('cafe_reviews').delete().eq('id', reviewId);
  }
}

class MockCafeReviewRepository implements CafeReviewRepository {
  MockCafeReviewRepository({List<CafeReview>? initialReviews})
    : _reviews = [...?initialReviews];

  final List<CafeReview> _reviews;
  final List<({String userId, String cafeId, String url, int byteLength})>
  uploadedPhotos = [];
  int _seq = 1;

  @override
  Future<List<CafeReview>> fetchReviewsForCafe(String cafeId) async {
    final list = _reviews.where((r) => r.cafeId == cafeId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<List<CafeReview>> fetchReviewsByUser(String userId) async {
    final list = _reviews.where((r) => r.userId == userId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<String> uploadReviewPhoto({
    required String userId,
    required String cafeId,
    required Uint8List bytes,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final url =
        'https://mock.loka.id/review-photos/$userId/${cafeId}_$timestamp.jpg';
    uploadedPhotos.add((
      userId: userId,
      cafeId: cafeId,
      url: url,
      byteLength: bytes.length,
    ));
    return url;
  }

  @override
  Future<CafeReview> upsertReview({
    required LokaUser user,
    required String cafeId,
    required int rating,
    String? reviewText,
    String? photoUrl,
    String? photoCategory,
    DateTime? visitedAt,
  }) async {
    final now = DateTime.now();
    final trimmedText = reviewText?.trim();
    final normalizedText = (trimmedText != null && trimmedText.isNotEmpty)
        ? trimmedText
        : null;
    final trimmedPhotoUrl = photoUrl?.trim();
    final normalizedPhotoUrl =
        (trimmedPhotoUrl != null && trimmedPhotoUrl.isNotEmpty)
        ? trimmedPhotoUrl
        : null;
    final trimmedPhotoCategory = photoCategory?.trim();
    final normalizedPhotoCategory =
        (trimmedPhotoCategory != null && trimmedPhotoCategory.isNotEmpty)
        ? trimmedPhotoCategory
        : null;
    final idx = _reviews.indexWhere(
      (r) => r.cafeId == cafeId && r.userId == user.id,
    );

    if (idx != -1) {
      final updated = _reviews[idx].copyWith(
        reviewerName: user.displayName,
        rating: rating.clamp(1, 5),
        reviewText: normalizedText,
        clearReviewText: normalizedText == null,
        photoUrl: normalizedPhotoUrl,
        clearPhotoUrl: normalizedPhotoUrl == null,
        photoCategory: normalizedPhotoCategory,
        clearPhotoCategory: normalizedPhotoCategory == null,
        visitedAt: visitedAt ?? _reviews[idx].visitedAt,
        updatedAt: now,
      );
      _reviews[idx] = updated;
      return updated;
    }

    final created = CafeReview(
      id: 'mock-review-${_seq++}',
      cafeId: cafeId,
      userId: user.id,
      reviewerName: user.displayName,
      rating: rating.clamp(1, 5),
      reviewText: normalizedText,
      photoUrl: normalizedPhotoUrl,
      photoCategory: normalizedPhotoCategory,
      visitedAt: visitedAt ?? now,
      createdAt: now,
      updatedAt: now,
    );
    _reviews.add(created);
    return created;
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    _reviews.removeWhere((r) => r.id == reviewId);
  }
}

final cafeReviewRepositoryProvider = Provider<CafeReviewRepository>((ref) {
  if (ref.watch(isSupabaseActiveProvider)) {
    return SupabaseCafeReviewRepository(
      Supabase.instance.client,
      ref.watch(authRepositoryProvider),
    );
  }
  return MockCafeReviewRepository();
});

final cafeReviewsProvider = FutureProvider.family<List<CafeReview>, String>((
  ref,
  cafeId,
) async {
  return ref.watch(cafeReviewRepositoryProvider).fetchReviewsForCafe(cafeId);
});

final userReviewsProvider = FutureProvider<List<CafeReview>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(cafeReviewRepositoryProvider).fetchReviewsByUser(user.id);
});
