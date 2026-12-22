import 'package:flutter/foundation.dart';

@immutable
class CafeReview {
  const CafeReview({
    required this.id,
    required this.cafeId,
    required this.userId,
    required this.reviewerName,
    required this.rating,
    this.reviewText,
    this.photoUrl,
    this.photoCategory,
    required this.visitedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String cafeId;
  final String userId;
  final String reviewerName;
  final int rating;
  final String? reviewText;
  final String? photoUrl;
  final String? photoCategory;
  final DateTime visitedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  CafeReview copyWith({
    String? id,
    String? cafeId,
    String? userId,
    String? reviewerName,
    int? rating,
    String? reviewText,
    bool clearReviewText = false,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? photoCategory,
    bool clearPhotoCategory = false,
    DateTime? visitedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CafeReview(
      id: id ?? this.id,
      cafeId: cafeId ?? this.cafeId,
      userId: userId ?? this.userId,
      reviewerName: reviewerName ?? this.reviewerName,
      rating: rating ?? this.rating,
      reviewText: clearReviewText ? null : (reviewText ?? this.reviewText),
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      photoCategory: clearPhotoCategory
          ? null
          : (photoCategory ?? this.photoCategory),
      visitedAt: visitedAt ?? this.visitedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CafeReview.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final visitedRaw = json['visited_at']?.toString();
    final createdRaw = json['created_at']?.toString();
    final updatedRaw = json['updated_at']?.toString();
    final rawText = json['review_text']?.toString().trim();
    final rawPhotoUrl = json['photo_url']?.toString().trim();
    final rawPhotoCategory = json['photo_category']?.toString().trim();

    return CafeReview(
      id: (json['id'] ?? '').toString(),
      cafeId: (json['cafe_id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      reviewerName: (json['reviewer_name']?.toString().trim().isNotEmpty == true)
          ? json['reviewer_name'].toString().trim()
          : 'Warga WFC',
      rating: ((json['rating'] as num?)?.toInt() ?? 5).clamp(1, 5),
      reviewText: (rawText != null && rawText.isNotEmpty) ? rawText : null,
      photoUrl: (rawPhotoUrl != null && rawPhotoUrl.isNotEmpty)
          ? rawPhotoUrl
          : null,
      photoCategory: (rawPhotoCategory != null && rawPhotoCategory.isNotEmpty)
          ? rawPhotoCategory
          : null,
      visitedAt: DateTime.tryParse(visitedRaw ?? '') ?? now,
      createdAt: DateTime.tryParse(createdRaw ?? '') ?? now,
      updatedAt: DateTime.tryParse(updatedRaw ?? '') ?? now,
    );
  }
}
