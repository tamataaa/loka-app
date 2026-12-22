import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

/// Standard cafe photo categories used across Loka reviews.
class CafePhotoCategories {
  const CafePhotoCategories._();

  static const String workspace = 'Area Kerja / Interior';
  static const String foodAndDrink = 'Makanan & Minuman';
  static const String outdoor = 'Area Outdoor';
  static const String ambience = 'Suasana Kafe';

  static const List<String> all = [
    workspace,
    foodAndDrink,
    outdoor,
    ambience,
  ];
}

@immutable
class DetectedImageLabel {
  const DetectedImageLabel({required this.label, required this.confidence});

  final String label;
  final double confidence;
}

@immutable
class CafePhotoClassification {
  const CafePhotoClassification({
    required this.category,
    required this.confidence,
    required this.rawLabels,
    required this.isRelevant,
  });

  final String category;
  final double confidence;
  final List<String> rawLabels;
  final bool isRelevant;

  int get confidencePercent => (confidence * 100).round().clamp(0, 100);
}

abstract class CafePhotoClassifier {
  Future<CafePhotoClassification> classifyFile(String filePath);

  static const double minConfidenceThreshold = 0.55;

  static const Set<String> _workspaceKeywords = {
    'laptop',
    'computer',
    'desk',
    'table',
    'chair',
    'furniture',
    'room',
    'interior',
    'office',
    'lamp',
    'shelf',
  };

  static const Set<String> _foodAndDrinkKeywords = {
    'coffee',
    'drink',
    'beverage',
    'cup',
    'mug',
    'food',
    'dish',
    'pastry',
    'cake',
    'tableware',
    'plate',
    'glass',
  };

  static const Set<String> _outdoorKeywords = {
    'outdoor',
    'tree',
    'plant',
    'sky',
    'garden',
    'patio',
    'street',
    'building',
    'architecture',
    'sunlight',
  };

  static const Set<String> _ambienceKeywords = {
    'cafe',
    'coffeehouse',
    'restaurant',
    'shop',
    'lounge',
    'bar',
    'seating',
    'decor',
    'lighting',
  };

  static final RegExp _tokenSeparator = RegExp(r'[^a-z0-9]+');

  /// Pure label-to-category mapper enabling deterministic unit testing.
  static CafePhotoClassification classifyLabels(
    List<DetectedImageLabel> labels,
  ) {
    final filtered = labels
        .where((item) => item.confidence >= minConfidenceThreshold)
        .toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final rawLabels = filtered.take(3).map((e) => e.label).toList();
    if (filtered.isEmpty) {
      return const CafePhotoClassification(
        category: CafePhotoCategories.ambience,
        confidence: 0.0,
        rawLabels: [],
        isRelevant: false,
      );
    }

    var workspaceScore = 0.0;
    var foodScore = 0.0;
    var outdoorScore = 0.0;
    var ambienceScore = 0.0;

    var workspaceMax = 0.0;
    var foodMax = 0.0;
    var outdoorMax = 0.0;
    var ambienceMax = 0.0;

    for (final item in filtered) {
      final tokens = item.label
          .toLowerCase()
          .split(_tokenSeparator)
          .where((t) => t.isNotEmpty)
          .toSet();

      if (tokens.any(_foodAndDrinkKeywords.contains)) {
        foodScore += item.confidence;
        foodMax = math.max(foodMax, item.confidence);
      }
      if (tokens.any(_workspaceKeywords.contains)) {
        workspaceScore += item.confidence;
        workspaceMax = math.max(workspaceMax, item.confidence);
      }
      if (tokens.any(_outdoorKeywords.contains)) {
        outdoorScore += item.confidence;
        outdoorMax = math.max(outdoorMax, item.confidence);
      }
      if (tokens.any(_ambienceKeywords.contains)) {
        ambienceScore += item.confidence;
        ambienceMax = math.max(ambienceMax, item.confidence);
      }
    }

    final candidates = [
      (
        category: CafePhotoCategories.foodAndDrink,
        score: foodScore,
        maxConfidence: foodMax,
      ),
      (
        category: CafePhotoCategories.workspace,
        score: workspaceScore,
        maxConfidence: workspaceMax,
      ),
      (
        category: CafePhotoCategories.outdoor,
        score: outdoorScore,
        maxConfidence: outdoorMax,
      ),
    ]..sort((a, b) => b.score.compareTo(a.score));

    final best = candidates.first;
    if (best.score > 0) {
      return CafePhotoClassification(
        category: best.category,
        confidence: best.maxConfidence.clamp(0.0, 1.0),
        rawLabels: rawLabels,
        isRelevant: true,
      );
    }

    if (ambienceScore > 0) {
      return CafePhotoClassification(
        category: CafePhotoCategories.ambience,
        confidence: ambienceMax.clamp(0.0, 1.0),
        rawLabels: rawLabels,
        isRelevant: true,
      );
    }

    return CafePhotoClassification(
      category: CafePhotoCategories.ambience,
      confidence: filtered.first.confidence.clamp(0.0, 1.0),
      rawLabels: rawLabels,
      isRelevant: false,
    );
  }
}

/// On-device Google ML Kit image labeler wrapper.
class MlKitCafePhotoClassifier implements CafePhotoClassifier {
  @override
  Future<CafePhotoClassification> classifyFile(String filePath) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const CafePhotoClassification(
        category: CafePhotoCategories.ambience,
        confidence: 0.0,
        rawLabels: [],
        isRelevant: false,
      );
    }

    final labeler = ImageLabeler(
      options: ImageLabelerOptions(
        confidenceThreshold: CafePhotoClassifier.minConfidenceThreshold,
      ),
    );
    try {
      final inputImage = InputImage.fromFilePath(filePath);
      final labels = await labeler.processImage(inputImage);
      final detected = labels
          .map(
            (l) => DetectedImageLabel(label: l.label, confidence: l.confidence),
          )
          .toList();
      return CafePhotoClassifier.classifyLabels(detected);
    } catch (e) {
      debugPrint('[LokaML] Gagal mengklasifikasi foto: $e');
      return const CafePhotoClassification(
        category: CafePhotoCategories.ambience,
        confidence: 0.0,
        rawLabels: [],
        isRelevant: false,
      );
    } finally {
      await labeler.close();
    }
  }
}

final cafePhotoClassifierProvider = Provider<CafePhotoClassifier>(
  (ref) => MlKitCafePhotoClassifier(),
);
