import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';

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
    expect(result.downloadMbps, greaterThan(0));
    expect(result.uploadMbps, greaterThan(0));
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
}
