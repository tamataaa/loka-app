import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:loka/core/config/env_config.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

@immutable
class MlSentimentResult {
  const MlSentimentResult({
    required this.sentiment,
    required this.confidence,
    required this.probabilities,
  });

  final String sentiment;
  final double confidence;
  final Map<String, double> probabilities;

  int get confidencePercent => (confidence * 100).round().clamp(0, 100);

  factory MlSentimentResult.fromJson(Map<String, dynamic> json) {
    final rawProbs = json['probabilities'];
    final probs = <String, double>{};
    if (rawProbs is Map) {
      rawProbs.forEach((key, value) {
        if (value is num) probs[key.toString()] = value.toDouble();
      });
    }
    return MlSentimentResult(
      sentiment: (json['sentiment'] ?? 'Netral').toString(),
      confidence: ((json['confidence'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      probabilities: probs,
    );
  }
}

@immutable
class MlWfcClassResult {
  const MlWfcClassResult({
    required this.wfcClass,
    required this.confidence,
    required this.wfcScore,
    required this.probabilities,
  });

  final String wfcClass;
  final double confidence;
  final int wfcScore;
  final Map<String, double> probabilities;

  int get confidencePercent => (confidence * 100).round().clamp(0, 100);

  factory MlWfcClassResult.fromJson(Map<String, dynamic> json) {
    final rawProbs = json['probabilities'];
    final probs = <String, double>{};
    if (rawProbs is Map) {
      rawProbs.forEach((key, value) {
        if (value is num) probs[key.toString()] = value.toDouble();
      });
    }
    return MlWfcClassResult(
      wfcClass: (json['wfc_class'] ?? 'Cocok Nugas').toString(),
      confidence: ((json['confidence'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      wfcScore: ((json['wfc_score'] as num?)?.toInt() ?? 0).clamp(0, 100),
      probabilities: probs,
    );
  }
}

@immutable
class MlClusterResult {
  const MlClusterResult({
    required this.clusterId,
    required this.clusterLabel,
    this.name,
  });

  final int clusterId;
  final String clusterLabel;
  final String? name;

  factory MlClusterResult.fromJson(Map<String, dynamic> json) {
    return MlClusterResult(
      clusterId: (json['cluster_id'] as num?)?.toInt() ?? 0,
      clusterLabel: (json['cluster_label'] ?? 'Meeting & Santai').toString(),
      name: json['name']?.toString(),
    );
  }
}

@immutable
class MlHourlyPrediction {
  const MlHourlyPrediction({
    required this.hour,
    required this.timeLabel,
    required this.predictedMbps,
    required this.crowdScore,
  });

  final int hour;
  final String timeLabel;
  final double predictedMbps;
  final double crowdScore;

  factory MlHourlyPrediction.fromJson(Map<String, dynamic> json) {
    return MlHourlyPrediction(
      hour: (json['hour'] as num?)?.toInt() ?? 8,
      timeLabel: (json['time_label'] ?? '08:00').toString(),
      predictedMbps: (json['predicted_mbps'] as num?)?.toDouble() ?? 0.0,
      crowdScore: ((json['crowd_score'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        100.0,
      ),
    );
  }
}

@immutable
class MlBestTimeResult {
  const MlBestTimeResult({
    required this.dayOfWeek,
    required this.dayName,
    required this.isWeekend,
    required this.hourlyPredictions,
    required this.bestHours,
    required this.summary,
  });

  final int dayOfWeek;
  final String dayName;
  final bool isWeekend;
  final List<MlHourlyPrediction> hourlyPredictions;
  final List<MlHourlyPrediction> bestHours;
  final String summary;

  factory MlBestTimeResult.fromJson(Map<String, dynamic> json) {
    final rawHourly = (json['hourly_predictions'] as List?) ?? const [];
    final rawBest = (json['best_hours'] as List?) ?? const [];
    return MlBestTimeResult(
      dayOfWeek: (json['day_of_week'] as num?)?.toInt() ?? 0,
      dayName: (json['day_name'] ?? 'Senin').toString(),
      isWeekend: json['is_weekend'] == true,
      hourlyPredictions: rawHourly
          .whereType<Map<String, dynamic>>()
          .map(MlHourlyPrediction.fromJson)
          .toList(),
      bestHours: rawBest
          .whereType<Map<String, dynamic>>()
          .map(MlHourlyPrediction.fromJson)
          .toList(),
      summary: (json['summary'] ?? '').toString(),
    );
  }
}

@immutable
class CafeMlInsight {
  const CafeMlInsight({this.wfcClass, this.cluster});

  final MlWfcClassResult? wfcClass;
  final MlClusterResult? cluster;
}

/// Safe HTTP client wrapping Loka's optional Python FastAPI ML service.
/// All methods catch timeouts, offline errors, and malformed responses,
/// returning `null` so the app keeps working seamlessly without the ML server.
class LokaMlApiService {
  LokaMlApiService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 25),
  }) : _injectedClient = client,
       _baseUrl = (baseUrl ?? EnvConfig.mlServiceUrl).trim().replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final http.Client? _injectedClient;
  final String _baseUrl;
  final Duration timeout;

  String get baseUrl => _baseUrl;

  /// Non-blocking health check designed for fire-and-forget warmup on app start
  /// so cloud hosts like Render Free Tier begin waking from cold start early.
  Future<bool> warmUp() async {
    final ownsClient = _injectedClient == null;
    final client = _injectedClient ?? http.Client();
    try {
      final uri = Uri.parse('$_baseUrl/health');
      final response = await client.get(uri).timeout(timeout);
      final ok = response.statusCode >= 200 && response.statusCode < 300;
      if (!ok) {
        debugPrint('[LokaML-API] /health HTTP ${response.statusCode}');
      }
      return ok;
    } catch (e) {
      debugPrint('[LokaML-API] /health warmUp offline/error: $e');
      return false;
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  static int outletScoreFor(OutletAvailability level) {
    return switch (level) {
      OutletAvailability.abundant => 5,
      OutletAvailability.moderate => 3,
      OutletAvailability.scarce => 2,
    };
  }

  static int noiseLevelFor(NoiseLevel level) {
    return switch (level) {
      NoiseLevel.quiet => 1,
      NoiseLevel.moderate => 3,
      NoiseLevel.lively => 5,
    };
  }

  static int priceLevelFor(int minMenuPriceIdr) {
    if (minMenuPriceIdr <= 16000) return 1;
    if (minMenuPriceIdr <= 28000) return 2;
    return 3;
  }

  /// Ensures `/ml/best-time` never receives `<= 0` when a cafe has not yet had
  /// a community speedtest measurement.
  static double effectiveBaseMbps(double avgWifiDownMbps) {
    return avgWifiDownMbps > 0 ? avgWifiDownMbps : 25.0;
  }

  Future<Map<String, dynamic>?> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final ownsClient = _injectedClient == null;
    final client = _injectedClient ?? http.Client();
    try {
      final uri = Uri.parse('$_baseUrl$path');
      final response = await client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('[LokaML-API] $path HTTP ${response.statusCode}');
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (e) {
      debugPrint('[LokaML-API] $path offline/error: $e');
      return null;
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  Future<MlSentimentResult?> predictSentiment(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return null;
    final json = await _postJson('/ml/sentiment', {'text': cleaned});
    if (json == null) return null;
    return MlSentimentResult.fromJson(json);
  }

  Future<MlWfcClassResult?> predictWfcClass(
    CafeSpot cafe, {
    double averageRating = 4.2,
    double pingMs = 30.0,
  }) async {
    final baseDown = effectiveBaseMbps(cafe.avgWifiDownMbps);
    final baseUp = cafe.avgWifiUpMbps > 0
        ? cafe.avgWifiUpMbps
        : (baseDown * 0.45);
    final json = await _postJson('/ml/wfc-class', {
      'download_mbps': baseDown,
      'upload_mbps': baseUp,
      'ping_ms': pingMs,
      'outlet_score': outletScoreFor(cafe.outletAvailability),
      'noise_level': noiseLevelFor(cafe.noiseLevel),
      'rating': averageRating.clamp(1.0, 5.0),
    });
    if (json == null) return null;
    return MlWfcClassResult.fromJson(json);
  }

  Future<MlClusterResult?> predictCluster(
    CafeSpot cafe, {
    double averageRating = 4.2,
  }) async {
    final json = await _postJson('/ml/cluster', {
      'name': cafe.name,
      'download_mbps': effectiveBaseMbps(cafe.avgWifiDownMbps),
      'outlet_score': outletScoreFor(cafe.outletAvailability),
      'noise_level': noiseLevelFor(cafe.noiseLevel),
      'price_level': priceLevelFor(cafe.minMenuPriceIdr),
      'rating': averageRating.clamp(1.0, 5.0),
    });
    if (json == null) return null;
    return MlClusterResult.fromJson(json);
  }

  Future<MlBestTimeResult?> predictBestTime({
    required double baseDownloadMbps,
    required int dayOfWeek,
  }) async {
    final json = await _postJson('/ml/best-time', {
      'base_download_mbps': effectiveBaseMbps(baseDownloadMbps),
      'day_of_week': dayOfWeek.clamp(0, 6),
    });
    if (json == null) return null;
    return MlBestTimeResult.fromJson(json);
  }
}

final lokaMlApiServiceProvider = Provider<LokaMlApiService>(
  (ref) => LokaMlApiService(),
);

final cafeMlInsightProvider = FutureProvider.family<CafeMlInsight?, CafeSpot>((
  ref,
  cafe,
) async {
  final service = ref.watch(lokaMlApiServiceProvider);
  final results = await Future.wait<Object?>([
    service.predictWfcClass(cafe),
    service.predictCluster(cafe),
  ]);
  final wfcClass = results[0] as MlWfcClassResult?;
  final cluster = results[1] as MlClusterResult?;
  if (wfcClass == null && cluster == null) return null;
  return CafeMlInsight(wfcClass: wfcClass, cluster: cluster);
});

typedef CafeBestTimeQuery = ({String cafeId, double baseMbps, int dayOfWeek});

final cafeBestTimeProvider =
    FutureProvider.family<MlBestTimeResult?, CafeBestTimeQuery>((
      ref,
      query,
    ) async {
      final service = ref.watch(lokaMlApiServiceProvider);
      return service.predictBestTime(
        baseDownloadMbps: query.baseMbps,
        dayOfWeek: query.dayOfWeek,
      );
    });
