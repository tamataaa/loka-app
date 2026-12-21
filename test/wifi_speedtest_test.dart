import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:loka/features/contribute/data/network_info_service.dart';
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';
import 'package:loka/features/contribute/presentation/widgets/loka_speed_gauge.dart';

class _FakeSpeedtestHttpClient extends http.BaseClient {
  _FakeSpeedtestHttpClient({
    required this.downloadChunkSize,
    required this.downloadChunkCount,
  });

  final int downloadChunkSize;
  final int downloadChunkCount;
  final Duration chunkDelay = const Duration(milliseconds: 25);
  final Duration uploadDelay = const Duration(milliseconds: 30);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;

    if (request.method == 'GET' && path.contains('__down')) {
      final bytesParam = int.tryParse(
        request.url.queryParameters['bytes'] ?? '0',
      );
      if (bytesParam == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          200,
          contentLength: 0,
        );
      }

      final controller = StreamController<List<int>>();
      unawaited(() async {
        final chunk = Uint8List(downloadChunkSize);
        for (var i = 0; i < downloadChunkCount; i++) {
          if (controller.isClosed) break;
          controller.add(chunk);
          await Future<void>.delayed(chunkDelay);
        }
        if (!controller.isClosed) await controller.close();
      }());

      return http.StreamedResponse(
        controller.stream,
        200,
        contentLength: downloadChunkSize * downloadChunkCount,
      );
    }

    if (request.method == 'POST' && path.contains('__up')) {
      await request.finalize().toBytes();
      await Future<void>.delayed(uploadDelay);
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        200,
      );
    }

    return http.StreamedResponse(const Stream<List<int>>.empty(), 404);
  }
}

void main() {
  test('WifiSpeedtestService emits ping, download, upload, and done stages', () async {
    final client = _FakeSpeedtestHttpClient(
      downloadChunkSize: 125000,
      downloadChunkCount: 4,
    );
    final service = WifiSpeedtestService(
      client: client,
      uploadPayloadBytes: 250000,
    );

    final stages = <SpeedtestStage>[];
    final result = await service.run(
      onProgress: (p) => stages.add(p.stage),
    );

    expect(stages, contains(SpeedtestStage.ping));
    expect(stages, contains(SpeedtestStage.download));
    expect(stages, contains(SpeedtestStage.upload));
    expect(stages.last, SpeedtestStage.done);
    expect(result.pingMs, greaterThanOrEqualTo(1));
    expect(result.downloadPingMs, isNotNull);
    expect(result.downloadPingMs!, greaterThanOrEqualTo(1));
    expect(result.uploadPingMs, isNotNull);
    expect(result.uploadPingMs!, greaterThanOrEqualTo(1));
    expect(result.downloadMbps, greaterThan(0));
    expect(result.uploadMbps, greaterThan(0));
  });

  test('LokaSpeedGauge maps non-linear Mbps scale stops evenly', () {
    expect(LokaSpeedGauge.mbpsToNormalized(-5), 0.0);
    expect(LokaSpeedGauge.mbpsToNormalized(0), 0.0);
    expect(LokaSpeedGauge.mbpsToNormalized(5), closeTo(1 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(10), closeTo(2 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(50), closeTo(3 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(100), closeTo(4 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(250), closeTo(5 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(500), closeTo(6 / 7, 1e-6));
    expect(LokaSpeedGauge.mbpsToNormalized(1000), 1.0);
    expect(LokaSpeedGauge.mbpsToNormalized(1500), 1.0);

    final mid = LokaSpeedGauge.mbpsToNormalized(81.4);
    expect(mid, greaterThan(3 / 7));
    expect(mid, lessThan(4 / 7));
  });

  test('WfcSuitabilityScores returns 0 when idle and scales with metrics', () {
    final idle = WfcSuitabilityScores.fromMeasurements(
      downloadMbps: null,
      uploadMbps: null,
      pingMs: null,
    );
    expect(idle.browsing, 0);
    expect(idle.videoCall, 0);
    expect(idle.streaming, 0);
    expect(idle.largeUpload, 0);

    final good = WfcSuitabilityScores.fromMeasurements(
      downloadMbps: 81.4,
      uploadMbps: 24.7,
      pingMs: 18,
    );
    expect(good.browsing, 5);
    expect(good.videoCall, 5);
    expect(good.streaming, 5);
    expect(good.largeUpload, 3);

    final highPing = WfcSuitabilityScores.fromMeasurements(
      downloadMbps: 80,
      uploadMbps: 40,
      pingMs: 220,
    );
    expect(highPing.videoCall, 3);
  });

  test('WifiSpeedtestService respects cancellation flag', () async {
    final client = _FakeSpeedtestHttpClient(
      downloadChunkSize: 10000,
      downloadChunkCount: 2,
    );
    final service = WifiSpeedtestService(
      client: client,
      uploadPayloadBytes: 10000,
    );

    await expectLater(
      service.run(
        onProgress: (_) {},
        isCancelled: () => true,
      ),
      throwsA(isA<SpeedtestCancelledException>()),
    );
  });

  test('IspInfoService cleans ASN prefix and handles fallback safely', () async {
    expect(
      IspInfoService.cleanIspName('AS17451 Biznet Networks'),
      'Biznet Networks',
    );
    expect(
      IspInfoService.cleanIspName('AS7713   Telkom Indonesia '),
      'Telkom Indonesia',
    );
    expect(IspInfoService.cleanIspName('IndiHome'), 'IndiHome');

    final primaryClient = _MockJsonClient((uri) async {
      if (uri.host == 'ipinfo.io') {
        return http.Response(
          '{"org": "AS17451 Biznet Networks", "city": "Semarang"}',
          200,
        );
      }
      return http.Response('', 404);
    });
    final primaryInfo = await IspInfoService(
      client: primaryClient,
    ).fetchIspInfo();
    expect(primaryInfo, isNotNull);
    expect(primaryInfo!.ispName, 'Biznet Networks');
    expect(primaryInfo.city, 'Semarang');
    expect(primaryInfo.displayLabel, 'Biznet Networks · Semarang');

    final fallbackClient = _MockJsonClient((uri) async {
      if (uri.host == 'ipinfo.io') return http.Response('err', 500);
      if (uri.host == 'ip-api.com') {
        return http.Response(
          '{"status": "success", "isp": "AS7713 Telkom Indonesia", "city": "Semarang"}',
          200,
        );
      }
      return http.Response('', 404);
    });
    final fallbackInfo = await IspInfoService(
      client: fallbackClient,
    ).fetchIspInfo();
    expect(fallbackInfo, isNotNull);
    expect(fallbackInfo!.ispName, 'Telkom Indonesia');
    expect(fallbackInfo.city, 'Semarang');

    final failingClient = _MockJsonClient(
      (_) async => http.Response('offline', 503),
    );
    expect(
      await IspInfoService(client: failingClient).fetchIspInfo(),
      isNull,
    );
  });

  test('mapConnectivityResults maps wifi, mobile, and none accurately', () {
    expect(
      mapConnectivityResults([
        ConnectivityResult.mobile,
        ConnectivityResult.wifi,
      ]),
      ConnectionKind.wifi,
    );
    expect(
      mapConnectivityResults([ConnectivityResult.mobile]),
      ConnectionKind.mobile,
    );
    expect(
      mapConnectivityResults([ConnectivityResult.none]),
      ConnectionKind.none,
    );
    expect(mapConnectivityResults([]), ConnectionKind.none);
  });
}

class _MockJsonClient extends http.BaseClient {
  _MockJsonClient(this._handler);

  final Future<http.Response> Function(Uri uri) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _handler(request.url);
    return http.StreamedResponse(
      Stream<List<int>>.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}
