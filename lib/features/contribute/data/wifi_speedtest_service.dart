import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'speedtest_http_client.dart';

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

/// Measures Wi-Fi latency, download, and upload throughput using parallel
/// multi-stream HTTPS transfers against Cloudflare edge endpoints (with
/// automatic public fallback servers), TCP slow-start warm-up trimming, and
/// immediate socket cleanup.
class WifiSpeedtestService {
  WifiSpeedtestService({
    http.Client? client,
    Uri? pingUri,
    Uri? downloadUri,
    List<Uri>? fallbackDownloadUris,
    Uri? uploadUri,
    this.pingAttempts = 5,
    this.downloadStreams = 4,
    this.uploadStreams = 3,
    this.uploadChunkBytes = 2000000,
    this.downloadDuration = const Duration(milliseconds: 6500),
    this.uploadDuration = const Duration(milliseconds: 5500),
    this.warmupDuration = const Duration(milliseconds: 1500),
    this.firstByteTimeout = const Duration(seconds: 3),
    this.updateInterval = const Duration(milliseconds: 200),
  }) : _injectedClient = client,
       _pingUri =
           pingUri ?? Uri.parse('https://speed.cloudflare.com/__down?bytes=0'),
       _downloadUri =
           downloadUri ??
           Uri.parse('https://speed.cloudflare.com/__down?bytes=10000000'),
       _fallbackDownloadUris =
           fallbackDownloadUris ??
           [
             Uri.parse('https://proof.ovh.net/files/10Mb.dat'),
             Uri.parse('https://ash-speed.hetzner.com/100MB.bin'),
           ],
       _uploadUri = uploadUri ?? Uri.parse('https://speed.cloudflare.com/__up');

  static const Map<String, String> standardHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    'Accept': '*/*',
    'Cache-Control': 'no-cache',
  };

  final http.Client? _injectedClient;
  final Uri _pingUri;
  final Uri _downloadUri;
  final List<Uri> _fallbackDownloadUris;
  final Uri _uploadUri;
  final int pingAttempts;
  final int downloadStreams;
  final int uploadStreams;
  final int uploadChunkBytes;
  final Duration downloadDuration;
  final Duration uploadDuration;
  final Duration warmupDuration;
  final Duration firstByteTimeout;
  final Duration updateInterval;

  void Function()? _activeAbort;

  /// Immediately cancels timers and force-closes active sockets for any running
  /// measurement (e.g. when the user taps cancel or leaves the screen).
  void abortActiveRun() {
    final abort = _activeAbort;
    _activeAbort = null;
    abort?.call();
  }

  static double _round1(double value) => (value * 10).round() / 10.0;

  /// Drops the first sample (DNS lookup & TLS handshake warm-up) when multiple
  /// samples exist and returns the rounded median of the remaining latencies.
  static int computeSteadyPingMs(List<int> samples) {
    if (samples.isEmpty) return 1;
    final steady = samples.length > 1 ? samples.sublist(1) : [...samples];
    steady.sort();
    final mid = steady.length ~/ 2;
    final median = steady.length.isOdd
        ? steady[mid].toDouble()
        : (steady[mid - 1] + steady[mid]) / 2.0;
    return median.round().clamp(1, 9999);
  }

  double _computeMbps({
    required int totalBytes,
    required int totalElapsedUs,
    required bool hasWarmup,
    required int warmupBytes,
    required int warmupElapsedUs,
    bool preferSteady = true,
  }) {
    if (totalBytes <= 0 || totalElapsedUs <= 0) return 0.0;
    if (preferSteady && hasWarmup) {
      final steadyBytes = totalBytes - warmupBytes;
      final steadySec = (totalElapsedUs - warmupElapsedUs) / 1000000.0;
      if (steadyBytes > 0 && steadySec >= 0.3) {
        return _round1((steadyBytes * 8.0) / (steadySec * 1000000.0));
      }
    }
    final totalSec = (totalElapsedUs / 1000000.0).clamp(0.001, 120.0);
    return _round1((totalBytes * 8.0) / (totalSec * 1000000.0));
  }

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

  SpeedtestClientHandle _openHandle() {
    final injected = _injectedClient;
    if (injected != null) {
      return SpeedtestClientHandle(client: injected, forceClose: () {});
    }
    return createSpeedtestClientHandle();
  }

  Future<int?> _measureSinglePing(
    http.Client client, {
    required int nonce,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    try {
      final sw = Stopwatch()..start();
      final response = await client
          .get(
            _cacheBust(_pingUri, nonce),
            headers: standardHeaders,
          )
          .timeout(timeout);
      sw.stop();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '[LokaSpeedtest] Ping HTTP ${response.statusCode} from $_pingUri',
        );
        return null;
      }
      return sw.elapsedMilliseconds.clamp(1, 9999);
    } catch (e) {
      debugPrint('[LokaSpeedtest] Ping error: $e');
      return null;
    }
  }

  Future<double?> _runDownloadAttempt({
    required Uri endpoint,
    required bool ownsClients,
    required int pingMs,
    required int? Function() getDownloadPingMs,
    required int Function() nextNonce,
    required bool Function() cancelled,
    required void Function(void Function() abort) registerAbort,
    required void Function(SpeedtestProgress progress) onProgress,
  }) async {
    final dlHandle = _openHandle();
    var dlStopped = false;
    var dlTotalBytes = 0;
    var dlHasWarmup = false;
    var dlWarmupBytes = 0;
    var dlWarmupElapsedUs = 0;
    Timer? dlTimer;
    Timer? firstByteTimer;
    final dlSubscriptions = <StreamSubscription<List<int>>>[];
    final dlCompleters = <Completer<void>>[];
    final dlStopwatch = Stopwatch();

    void captureDlWarmup() {
      if (!dlStopwatch.isRunning) return;
      if (!dlHasWarmup && dlStopwatch.elapsed >= warmupDuration) {
        dlHasWarmup = true;
        dlWarmupBytes = dlTotalBytes;
        dlWarmupElapsedUs = dlStopwatch.elapsedMicroseconds;
      }
    }

    void stopDownload() {
      if (dlStopped) return;
      dlStopped = true;
      firstByteTimer?.cancel();
      dlTimer?.cancel();
      for (final sub in List<StreamSubscription<List<int>>>.of(
        dlSubscriptions,
      )) {
        unawaited(sub.cancel());
      }
      dlSubscriptions.clear();
      for (final completer in List<Completer<void>>.of(dlCompleters)) {
        if (!completer.isCompleted) completer.complete();
      }
      dlCompleters.clear();
      if (ownsClients) {
        dlHandle.forceClose();
      }
    }

    registerAbort(stopDownload);

    try {
      firstByteTimer = Timer(firstByteTimeout, () {
        if (dlTotalBytes == 0 && !dlStopped && !cancelled()) {
          debugPrint(
            '[LokaSpeedtest] 0 byte dalam ${firstByteTimeout.inSeconds}d dari $endpoint, beralih ke fallback...',
          );
          stopDownload();
        }
      });

      dlTimer = Timer.periodic(updateInterval, (_) {
        if (cancelled()) {
          stopDownload();
          return;
        }
        if (!dlStopwatch.isRunning) return;
        captureDlWarmup();
        final elapsedMs = dlStopwatch.elapsedMilliseconds;
        final fraction = downloadDuration.inMilliseconds > 0
            ? (elapsedMs / downloadDuration.inMilliseconds).clamp(0.0, 1.0)
            : 1.0;
        final liveMbps = _computeMbps(
          totalBytes: dlTotalBytes,
          totalElapsedUs: dlStopwatch.elapsedMicroseconds,
          hasWarmup: dlHasWarmup,
          warmupBytes: dlWarmupBytes,
          warmupElapsedUs: dlWarmupElapsedUs,
        );
        if (!dlStopped) {
          onProgress(
            SpeedtestProgress(
              stage: SpeedtestStage.download,
              progress: 0.15 + (0.45 * fraction),
              pingMs: pingMs,
              downloadPingMs: getDownloadPingMs(),
              liveMbps: liveMbps,
            ),
          );
        }
        if (dlStopwatch.elapsed >= downloadDuration) {
          stopDownload();
        }
      });

      Future<void> runDownloadWorker() async {
        while (!dlStopped && !cancelled()) {
          try {
            final request = http.Request(
              'GET',
              _cacheBust(endpoint, nextNonce()),
            )..headers.addAll({
                ...standardHeaders,
                'Accept-Encoding': 'identity',
              });
            final response = await dlHandle.client
                .send(request)
                .timeout(const Duration(seconds: 8));
            if (response.statusCode != 200) {
              debugPrint(
                '[LokaSpeedtest] Download HTTP ${response.statusCode} dari $endpoint',
              );
              break;
            }
            if (dlStopped || cancelled()) break;

            final completer = Completer<void>();
            dlCompleters.add(completer);
            late final StreamSubscription<List<int>> sub;
            sub = response.stream.listen(
              (chunk) {
                if (dlStopped || cancelled()) {
                  unawaited(sub.cancel());
                  if (!completer.isCompleted) completer.complete();
                  return;
                }
                if (chunk.isEmpty) return;
                if (!dlStopwatch.isRunning) {
                  dlStopwatch.start();
                  firstByteTimer?.cancel();
                }
                dlTotalBytes += chunk.length;
                captureDlWarmup();
              },
              onError: (Object error) {
                if (!dlStopped && !cancelled()) {
                  debugPrint(
                    '[LokaSpeedtest] Stream error dari $endpoint: $error',
                  );
                }
                if (!completer.isCompleted) completer.complete();
              },
              onDone: () {
                if (!completer.isCompleted) completer.complete();
              },
              cancelOnError: true,
            );
            dlSubscriptions.add(sub);
            await completer.future;
            dlSubscriptions.remove(sub);
            dlCompleters.remove(completer);
          } catch (e) {
            if (dlStopped || cancelled()) break;
            debugPrint('[LokaSpeedtest] Download gagal ($endpoint): $e');
            break;
          }
        }
      }

      final dlWorkers = List.generate(
        downloadStreams < 1 ? 1 : downloadStreams,
        (_) => runDownloadWorker(),
      );
      await Future.wait(dlWorkers);
      dlStopwatch.stop();
      stopDownload();

      if (dlTotalBytes == 0) return null;

      return _computeMbps(
        totalBytes: dlTotalBytes,
        totalElapsedUs: dlStopwatch.elapsedMicroseconds,
        hasWarmup: dlHasWarmup,
        warmupBytes: dlWarmupBytes,
        warmupElapsedUs: dlWarmupElapsedUs,
      );
    } finally {
      firstByteTimer?.cancel();
      dlTimer?.cancel();
      stopDownload();
      dlStopwatch.stop();
    }
  }

  Future<SpeedtestResult> run({
    required void Function(SpeedtestProgress progress) onProgress,
    bool Function()? isCancelled,
  }) async {
    final ownsClients = _injectedClient == null;
    final pingHandle = _openHandle();
    var nonceSeq = DateTime.now().microsecondsSinceEpoch;
    int nextNonce() => ++nonceSeq;
    bool cancelled() => isCancelled != null && isCancelled();

    try {
      // -----------------------------------------------------------------------
      // 1. Ping measurement: 5 samples, drop first (DNS/TLS), median of rest
      // -----------------------------------------------------------------------
      _checkCancelled(isCancelled);
      _activeAbort = () {
        if (ownsClients) pingHandle.forceClose();
      };
      onProgress(
        const SpeedtestProgress(stage: SpeedtestStage.ping, progress: 0.03),
      );

      final pingSamples = <int>[];
      final totalPings = pingAttempts < 1 ? 1 : pingAttempts;
      for (var i = 0; i < totalPings; i++) {
        _checkCancelled(isCancelled);
        final sample = await _measureSinglePing(
          pingHandle.client,
          nonce: nextNonce(),
        );
        if (sample != null) {
          pingSamples.add(sample);
        }
        final frac = (i + 1) / totalPings;
        onProgress(
          SpeedtestProgress(
            stage: SpeedtestStage.ping,
            progress: 0.03 + (0.12 * frac),
            pingMs: pingSamples.length > 1
                ? computeSteadyPingMs(pingSamples)
                : (pingSamples.isNotEmpty ? pingSamples.first : null),
          ),
        );
      }

      if (pingSamples.isEmpty) {
        throw Exception('Server ping tidak merespons. Periksa koneksi Wi-Fi.');
      }
      final pingMs = computeSteadyPingMs(pingSamples);

      // -----------------------------------------------------------------------
      // 2. Multi-stream parallel Download with automatic fallback endpoints
      // -----------------------------------------------------------------------
      _checkCancelled(isCancelled);
      onProgress(
        SpeedtestProgress(
          stage: SpeedtestStage.download,
          progress: 0.15,
          pingMs: pingMs,
        ),
      );

      int? downloadPingMs;
      final dlPingFuture = _measureSinglePing(
        pingHandle.client,
        nonce: nextNonce(),
      ).then((value) {
        downloadPingMs = value;
        return value;
      });

      final downloadCandidates = <Uri>[
        _downloadUri,
        ..._fallbackDownloadUris,
      ];
      double? measuredDownloadMbps;
      for (final endpoint in downloadCandidates) {
        _checkCancelled(isCancelled);
        final rate = await _runDownloadAttempt(
          endpoint: endpoint,
          ownsClients: ownsClients,
          pingMs: pingMs,
          getDownloadPingMs: () => downloadPingMs,
          nextNonce: nextNonce,
          cancelled: cancelled,
          registerAbort: (abortPhase) {
            _activeAbort = () {
              abortPhase();
              if (ownsClients) pingHandle.forceClose();
            };
          },
          onProgress: onProgress,
        );
        _checkCancelled(isCancelled);
        if (rate != null && rate > 0) {
          measuredDownloadMbps = rate;
          break;
        }
        debugPrint(
          '[LokaSpeedtest] Endpoint unduh $endpoint tidak menghasilkan data, mencoba cadangan...',
        );
      }

      downloadPingMs = await dlPingFuture;
      _checkCancelled(isCancelled);

      if (measuredDownloadMbps == null || measuredDownloadMbps <= 0) {
        throw Exception('Tidak ada data yang diterima saat uji unduh.');
      }
      final downloadMbps = measuredDownloadMbps;

      // -----------------------------------------------------------------------
      // 3. Multi-stream parallel Upload (3 streams, 2 MB chunks, safe fallback)
      // -----------------------------------------------------------------------
      _checkCancelled(isCancelled);
      final ulHandle = _openHandle();
      var ulStopped = false;
      var ulTotalBytes = 0;
      var ulHasWarmup = false;
      var ulWarmupBytes = 0;
      var ulWarmupElapsedUs = 0;
      int? uploadPingMs;
      Timer? ulTimer;
      final ulStopwatch = Stopwatch();
      final uploadPayload = Uint8List(uploadChunkBytes);

      void captureUlWarmup() {
        if (!ulStopwatch.isRunning) return;
        if (!ulHasWarmup && ulStopwatch.elapsed >= warmupDuration) {
          ulHasWarmup = true;
          ulWarmupBytes = ulTotalBytes;
          ulWarmupElapsedUs = ulStopwatch.elapsedMicroseconds;
        }
      }

      void stopUpload() {
        if (ulStopped) return;
        ulStopped = true;
        ulTimer?.cancel();
        if (ownsClients) {
          ulHandle.forceClose();
        }
      }

      _activeAbort = () {
        stopUpload();
        if (ownsClients) pingHandle.forceClose();
      };

      onProgress(
        SpeedtestProgress(
          stage: SpeedtestStage.upload,
          progress: 0.60,
          pingMs: pingMs,
          downloadPingMs: downloadPingMs,
          downloadMbps: downloadMbps,
        ),
      );

      double uploadMbps = 0.0;
      try {
        ulStopwatch.start();

        final ulPingFuture = _measureSinglePing(
          pingHandle.client,
          nonce: nextNonce(),
        ).then((value) {
          uploadPingMs = value;
          return value;
        });

        ulTimer = Timer.periodic(updateInterval, (_) {
          if (cancelled()) {
            stopUpload();
            return;
          }
          captureUlWarmup();
          final elapsedMs = ulStopwatch.elapsedMilliseconds;
          final fraction = uploadDuration.inMilliseconds > 0
              ? (elapsedMs / uploadDuration.inMilliseconds).clamp(0.0, 1.0)
              : 1.0;
          final liveMbps = _computeMbps(
            totalBytes: ulTotalBytes,
            totalElapsedUs: ulStopwatch.elapsedMicroseconds,
            hasWarmup: ulHasWarmup,
            warmupBytes: ulWarmupBytes,
            warmupElapsedUs: ulWarmupElapsedUs,
          );
          if (!ulStopped) {
            onProgress(
              SpeedtestProgress(
                stage: SpeedtestStage.upload,
                progress: 0.60 + (0.36 * fraction),
                pingMs: pingMs,
                downloadPingMs: downloadPingMs,
                uploadPingMs: uploadPingMs,
                downloadMbps: downloadMbps,
                liveMbps: liveMbps,
              ),
            );
          }
          if (ulStopwatch.elapsed >= uploadDuration) {
            stopUpload();
          }
        });

        Future<void> runUploadWorker() async {
          while (!ulStopped && !cancelled()) {
            try {
              final response = await ulHandle.client
                  .post(
                    _cacheBust(_uploadUri, nextNonce()),
                    headers: {
                      ...standardHeaders,
                      'Content-Type': 'application/octet-stream',
                    },
                    body: uploadPayload,
                  )
                  .timeout(const Duration(seconds: 8));
              if (ulStopped || cancelled()) break;
              if (response.statusCode >= 200 && response.statusCode < 300) {
                ulTotalBytes += uploadPayload.length;
                captureUlWarmup();
              } else {
                debugPrint(
                  '[LokaSpeedtest] Upload HTTP ${response.statusCode} dari $_uploadUri',
                );
                break;
              }
            } catch (e) {
              if (ulStopped || cancelled()) break;
              debugPrint('[LokaSpeedtest] Upload error ($_uploadUri): $e');
              await Future<void>.delayed(const Duration(milliseconds: 80));
            }
          }
        }

        final ulWorkers = List.generate(
          uploadStreams < 1 ? 1 : uploadStreams,
          (_) => runUploadWorker(),
        );
        await Future.wait(ulWorkers);
        ulStopwatch.stop();
        stopUpload();

        uploadPingMs = await ulPingFuture;
        _checkCancelled(isCancelled);

        if (ulTotalBytes > 0) {
          uploadMbps = _computeMbps(
            totalBytes: ulTotalBytes,
            totalElapsedUs: ulStopwatch.elapsedMicroseconds,
            hasWarmup: ulHasWarmup,
            warmupBytes: ulWarmupBytes,
            warmupElapsedUs: ulWarmupElapsedUs,
          );
        } else {
          // Safe lightweight fallback if large multi-stream upload timed out.
          uploadMbps = await _tryFallbackUpload(nextNonce());
        }
      } finally {
        stopUpload();
        ulStopwatch.stop();
      }

      _checkCancelled(isCancelled);

      // -----------------------------------------------------------------------
      // 4. Completed
      // -----------------------------------------------------------------------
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
      _activeAbort = null;
      if (ownsClients) {
        pingHandle.forceClose();
      }
    }
  }

  Future<double> _tryFallbackUpload(int nonce) async {
    final owns = _injectedClient == null;
    final handle = _openHandle();
    try {
      final fallbackSize = uploadChunkBytes < 262144 ? uploadChunkBytes : 262144;
      final payload = Uint8List(fallbackSize);
      final sw = Stopwatch()..start();
      final response = await handle.client
          .post(
            _cacheBust(_uploadUri, nonce),
            headers: {
              ...standardHeaders,
              'Content-Type': 'application/octet-stream',
            },
            body: payload,
          )
          .timeout(const Duration(seconds: 5));
      sw.stop();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '[LokaSpeedtest] Fallback upload HTTP ${response.statusCode}',
        );
        return 0.0;
      }
      final sec = (sw.elapsedMicroseconds / 1000000.0).clamp(0.001, 30.0);
      return _round1((fallbackSize * 8.0) / (sec * 1000000.0));
    } catch (e) {
      debugPrint('[LokaSpeedtest] Fallback upload error: $e');
      return 0.0;
    } finally {
      if (owns) handle.forceClose();
    }
  }
}

final wifiSpeedtestServiceProvider = Provider<WifiSpeedtestService>(
  (ref) => WifiSpeedtestService(),
);
