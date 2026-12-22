import 'package:http/http.dart' as http;

import 'speedtest_http_client.dart';

SpeedtestClientHandle createSpeedtestClientHandle() {
  final client = http.Client();
  return SpeedtestClientHandle(
    client: client,
    forceClose: client.close,
  );
}
