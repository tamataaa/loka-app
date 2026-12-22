import 'dart:io';

import 'package:http/io_client.dart';

import 'speedtest_http_client.dart';

SpeedtestClientHandle createSpeedtestClientHandle() {
  final ioClient = HttpClient()
    ..maxConnectionsPerHost = 8
    ..connectionTimeout = const Duration(seconds: 8)
    ..autoUncompress = false
    ..userAgent =
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
  return SpeedtestClientHandle(
    client: IOClient(ioClient),
    forceClose: () => ioClient.close(force: true),
  );
}
