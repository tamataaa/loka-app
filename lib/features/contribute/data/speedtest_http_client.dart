import 'package:http/http.dart' as http;

import 'speedtest_http_client_web.dart'
    if (dart.library.io) 'speedtest_http_client_io.dart' as impl;

/// Wrapper exposing an [http.Client] alongside a [forceClose] callback so
/// long-running speedtest streams can be terminated immediately on timeout or
/// cancellation.
class SpeedtestClientHandle {
  const SpeedtestClientHandle({
    required this.client,
    required this.forceClose,
  });

  final http.Client client;
  final void Function() forceClose;
}

SpeedtestClientHandle createSpeedtestClientHandle() =>
    impl.createSpeedtestClientHandle();
