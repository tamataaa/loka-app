import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

enum SpeedtestStage { idle, ping, download, upload, done, error }

class SpeedtestCancelledException implements Exception {
  const SpeedtestCancelledException();

  @override
  String toString() => 'Pengukuran Wi-Fi dibatalkan.';
}

@immutable
class SpeedtestProgress {
  const SpeedtestProgress({
    required this.stage,
    required this.progress,
    this.pingMs,
    this.downloadPingMs,
    this.uploadPingMs,
    this.downloadMbps,
    this.uploadMbps,
    this.liveMbps,
    this.errorMessage,
  });

  final SpeedtestStage stage;
  final double progress;
  final int? pingMs;
  final int? downloadPingMs;
  final int? uploadPingMs;
  final double? downloadMbps;
  final double? uploadMbps;
  final double? liveMbps;
  final String? errorMessage;

  static const idle = SpeedtestProgress(
    stage: SpeedtestStage.idle,
    progress: 0,
  );
}

@immutable
class SpeedtestResult {
  const SpeedtestResult({
    required this.downloadMbps,
    required this.uploadMbps,
    required this.pingMs,
    this.downloadPingMs,
    this.uploadPingMs,
    required this.measuredAt,
  });

  final double downloadMbps;
  final double uploadMbps;
  final int pingMs;
  final int? downloadPingMs;
  final int? uploadPingMs;
  final DateTime measuredAt;
}

/// Measures approximate real-time Wi-Fi ping, download, and upload throughput
/// over HTTPS using lightweight Cloudflare speedtest endpoints.
class WifiSpeedtestService {
  WifiSpeedtestService({
    http.Client? client,
    Uri? pingUri,
    Uri? downloadUri,
    Uri? uploadUri,
    this.uploadPayloadBytes = 1500000,
    this.downloadMaxDuration = const Duration(seconds: 8),
  }) : _injectedClient = client,
       _pingUri =
           pingUri ?? Uri.parse('https://speed.cloudflare.com/__down?bytes=0'),
       _downloadUri =
           downloadUri ??
           Uri.parse('https://speed.cloudflare.com/__down?bytes=5000000'),
       _uploadUri = uploadUri ?? Uri.parse('https://speed.cloudflare.com/__up');

  final http.Client? _injectedClient;
  final Uri _pingUri;
  final Uri _downloadUri;
  final Uri _uploadUri;
  final int uploadPayloadBytes;
  final Duration downloadMaxDuration;

  static double _round1(double value) => (value * 10).round() / 10.0;

  Uri _cacheBust(Uri base, int nonce) {
    final params = Map<String, String>.from(base.queryParameters);
    params['t'] = nonce.toString();
    return base.replace(queryParameters: params);
  }

  void _checkCancelled(bool Function()? isCancelled) {
    if (isCancelled != null && isCancelled()) {
      throw const SpeedtestCancelledException();
    }
  }

  Future<int?> _measureSinglePing(
    http.Client client, {
    required int nonce,
  }) async {
    try {
      final sw = Stopwatch()..start();
      final response = await client
          .get(_cacheBust(_pingUri, nonce))
          .timeout(const Duration(seconds: 5));
      sw.stop();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      return sw.elapsedMilliseconds.clamp(1, 9999);
    } catch (_) {
      return null;
    }
  }

  Future<SpeedtestResult> run({
    required void Function(SpeedtestProgress progress) onProgress,
    bool Function()? isCancelled,
  }) async {
    final ownsClient = _injectedClient == null;
    final client = _injectedClient ?? http.Client();

    try {
      // 1. Ping measurement (0.0 -> 0.15)
      _checkCancelled(isCancelled);
      onProgress(
        const SpeedtestProgress(stage: SpeedtestStage.ping, progress: 0.05),
      );

      final pingSamples = <int>[];
      for (var i = 0; i < 2; i++) {
        _checkCancelled(isCancelled);
        final sw = Stopwatch()..start();
        final response = await client
            .get(_cacheBust(_pingUri, DateTime.now().microsecondsSinceEpoch + i))
            .timeout(const Duration(seconds: 6));
        sw.stop();
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw Exception('Server ping merespons HTTP ${response.statusCode}.');
        }
        pingSamples.add(sw.elapsedMilliseconds.clamp(1, 9999));
      }
      final pingMs = pingSamples.reduce((a, b) => a < b ? a : b);

      // 2. Streamed Download measurement (0.15 -> 0.65)
      _checkCancelled(isCancelled);
      onProgress(
        SpeedtestProgress(
          stage: SpeedtestStage.download,
          progress: 0.15,
          pingMs: pingMs,
        ),
      );

      final downloadRequest = http.Request(
        'GET',
        _cacheBust(_downloadUri, DateTime.now().microsecondsSinceEpoch),
      );
      final streamedResponse = await client
          .send(downloadRequest)
          .timeout(const Duration(seconds: 10));

      if (streamedResponse.statusCode < 200 ||
          streamedResponse.statusCode >= 300) {
        throw Exception(
          'Server download merespons HTTP ${streamedResponse.statusCode}.',
        );
      }

      final expectedBytes =
          streamedResponse.contentLength ??
          int.tryParse(_downloadUri.queryParameters['bytes'] ?? '') ??
          5000000;

      final dlStopwatch = Stopwatch()..start();
      int? downloadPingMs;
      final dlPingFuture = _measureSinglePing(
        client,
        nonce: DateTime.now().microsecondsSinceEpoch + 101,
      ).then((value) {
        downloadPingMs = value;
        return value;
      });
      var bytesReceived = 0;
      var lastEmitMs = 0;

      final completer = Completer<void>();
      late final StreamSubscription<List<int>> subscription;
      subscription = streamedResponse.stream.listen(
        (chunk) {
          if (isCancelled != null && isCancelled()) {
            unawaited(subscription.cancel());
            if (!completer.isCompleted) {
              completer.completeError(const SpeedtestCancelledException());
            }
            return;
          }

          if (chunk.isEmpty) return;
          bytesReceived += chunk.length;

          final elapsedMs = dlStopwatch.elapsedMilliseconds;
          if (elapsedMs - lastEmitMs >= 120) {
            lastEmitMs = elapsedMs;
            final elapsedSec = elapsedMs / 1000.0;
            final liveMbps = elapsedSec > 0
                ? (bytesReceived * 8.0) / (elapsedSec * 1000000.0)
                : 0.0;
            final fraction = expectedBytes > 0
                ? (bytesReceived / expectedBytes).clamp(0.0, 1.0)
                : 0.5;
            onProgress(
              SpeedtestProgress(
                stage: SpeedtestStage.download,
                progress: 0.15 + (0.50 * fraction),
                pingMs: pingMs,
                downloadPingMs: downloadPingMs,
                liveMbps: _round1(liveMbps),
              ),
            );
          }

          if (dlStopwatch.elapsed >= downloadMaxDuration) {
            unawaited(subscription.cancel());
            if (!completer.isCompleted) completer.complete();
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );

      await completer.future;
      dlStopwatch.stop();
      downloadPingMs = await dlPingFuture;

      if (bytesReceived == 0) {
        throw Exception('Tidak ada data yang diterima saat uji unduh.');
      }

      final dlElapsedSec = (dlStopwatch.elapsedMicroseconds / 1000000.0).clamp(
        0.001,
        60.0,
      );
      final downloadMbps = _round1(
        (bytesReceived * 8.0) / (dlElapsedSec * 1000000.0),
      );

      // 3. Upload measurement (0.65 -> 0.95)
      _checkCancelled(isCancelled);
      onProgress(
        SpeedtestProgress(
          stage: SpeedtestStage.upload,
          progress: 0.68,
          pingMs: pingMs,
          downloadPingMs: downloadPingMs,
          downloadMbps: downloadMbps,
        ),
      );

      final chunkCount = uploadPayloadBytes >= 60000 ? 3 : 1;
      final baseChunkSize = uploadPayloadBytes ~/ chunkCount;
      var remainingBytes = uploadPayloadBytes;
      var uploadedBytes = 0;
      int? uploadPingMs;

      final ulStopwatch = Stopwatch()..start();
      final ulPingFuture = _measureSinglePing(
        client,
        nonce: DateTime.now().microsecondsSinceEpoch + 202,
      ).then((value) {
        uploadPingMs = value;
        return value;
      });

      for (var i = 0; i < chunkCount; i++) {
        _checkCancelled(isCancelled);
        final chunkSize = i == chunkCount - 1 ? remainingBytes : baseChunkSize;
        remainingBytes -= chunkSize;
        final payload = Uint8List(chunkSize);
        final uploadResponse = await client
            .post(
              _cacheBust(_uploadUri, DateTime.now().microsecondsSinceEpoch + i),
              headers: {'Content-Type': 'application/octet-stream'},
              body: payload,
            )
            .timeout(const Duration(seconds: 10));

        if (uploadResponse.statusCode < 200 ||
            uploadResponse.statusCode >= 300) {
          throw Exception(
            'Server upload merespons HTTP ${uploadResponse.statusCode}.',
          );
        }

        _checkCancelled(isCancelled);
        uploadedBytes += chunkSize;
        final ulSoFarSec = (ulStopwatch.elapsedMicroseconds / 1000000.0).clamp(
          0.001,
          60.0,
        );
        final liveUploadMbps = _round1(
          (uploadedBytes * 8.0) / (ulSoFarSec * 1000000.0),
        );
        final fraction = uploadPayloadBytes > 0
            ? (uploadedBytes / uploadPayloadBytes).clamp(0.0, 1.0)
            : 1.0;

        onProgress(
          SpeedtestProgress(
            stage: SpeedtestStage.upload,
            progress: 0.68 + (0.27 * fraction),
            pingMs: pingMs,
            downloadPingMs: downloadPingMs,
            uploadPingMs: uploadPingMs,
            downloadMbps: downloadMbps,
            liveMbps: liveUploadMbps,
          ),
        );
      }

      ulStopwatch.stop();
      uploadPingMs = await ulPingFuture;

      _checkCancelled(isCancelled);
      final ulElapsedSec = (ulStopwatch.elapsedMicroseconds / 1000000.0).clamp(
        0.001,
        60.0,
      );
      final uploadMbps = _round1(
        (uploadPayloadBytes * 8.0) / (ulElapsedSec * 1000000.0),
      );

      // 4. Completed
      final result = SpeedtestResult(
        downloadMbps: downloadMbps,
        uploadMbps: uploadMbps,
        pingMs: pingMs,
        downloadPingMs: downloadPingMs,
        uploadPingMs: uploadPingMs,
        measuredAt: DateTime.now(),
      );

      onProgress(
        SpeedtestProgress(
          stage: SpeedtestStage.done,
          progress: 1.0,
          pingMs: result.pingMs,
          downloadPingMs: result.downloadPingMs,
          uploadPingMs: result.uploadPingMs,
          downloadMbps: result.downloadMbps,
          uploadMbps: result.uploadMbps,
        ),
      );
      return result;
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }
}

final wifiSpeedtestServiceProvider = Provider<WifiSpeedtestService>(
  (ref) => WifiSpeedtestService(),
);
