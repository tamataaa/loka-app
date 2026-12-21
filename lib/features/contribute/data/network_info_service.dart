import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

enum ConnectionKind { wifi, mobile, ethernet, none, unknown }

/// Maps a list of [ConnectivityResult] entries to a single primary [ConnectionKind].
ConnectionKind mapConnectivityResults(List<ConnectivityResult> results) {
  if (results.contains(ConnectivityResult.wifi)) return ConnectionKind.wifi;
  if (results.contains(ConnectivityResult.ethernet)) {
    return ConnectionKind.ethernet;
  }
  if (results.contains(ConnectivityResult.mobile)) return ConnectionKind.mobile;
  if (results.isEmpty ||
      results.every((result) => result == ConnectivityResult.none)) {
    return ConnectionKind.none;
  }
  return ConnectionKind.unknown;
}

abstract class NetworkConnectionService {
  Future<ConnectionKind> checkConnection();
  Stream<ConnectionKind> watchConnection();
}

class ConnectivityPlusNetworkService implements NetworkConnectionService {
  ConnectivityPlusNetworkService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<ConnectionKind> checkConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return mapConnectivityResults(results);
    } catch (_) {
      return ConnectionKind.unknown;
    }
  }

  @override
  Stream<ConnectionKind> watchConnection() {
    try {
      return _connectivity.onConnectivityChanged
          .map(mapConnectivityResults)
          .handleError((_) {});
    } catch (_) {
      return const Stream<ConnectionKind>.empty();
    }
  }
}

@immutable
class NetworkIspInfo {
  const NetworkIspInfo({required this.ispName, this.city});

  final String ispName;
  final String? city;

  String get displayLabel {
    final trimmedCity = city?.trim();
    if (trimmedCity != null && trimmedCity.isNotEmpty) {
      return '$ispName · $trimmedCity';
    }
    return ispName;
  }
}

/// Lightweight public-API ISP & city lookup with automatic fallback and safe
/// timeout/error handling.
class IspInfoService {
  IspInfoService({
    http.Client? client,
    Uri? primaryUri,
    Uri? fallbackUri,
    this.timeout = const Duration(seconds: 4),
  }) : _injectedClient = client,
       _primaryUri = primaryUri ?? Uri.parse('https://ipinfo.io/json'),
       _fallbackUri =
           fallbackUri ??
           Uri.parse('http://ip-api.com/json?fields=status,isp,org,city');

  final http.Client? _injectedClient;
  final Uri _primaryUri;
  final Uri _fallbackUri;
  final Duration timeout;

  static final RegExp _asnPrefixRegex = RegExp(
    r'^AS\d+[\s\-:]+',
    caseSensitive: false,
  );
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Removes leading ASN identifiers (e.g. `AS17451 `) and normalizes spacing.
  static String cleanIspName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .replaceFirst(_asnPrefixRegex, '')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();
  }

  Future<NetworkIspInfo?> fetchIspInfo() async {
    final ownsClient = _injectedClient == null;
    final client = _injectedClient ?? http.Client();

    try {
      final primary = await _tryPrimary(client);
      if (primary != null) return primary;
      return await _tryFallback(client);
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  Future<NetworkIspInfo?> _tryPrimary(http.Client client) async {
    try {
      final response = await client.get(_primaryUri).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final rawOrg = decoded['org']?.toString() ?? '';
      final isp = cleanIspName(rawOrg);
      if (isp.isEmpty) return null;
      final rawCity = decoded['city']?.toString().trim();
      return NetworkIspInfo(
        ispName: isp,
        city: (rawCity != null && rawCity.isNotEmpty) ? rawCity : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<NetworkIspInfo?> _tryFallback(http.Client client) async {
    try {
      final response = await client.get(_fallbackUri).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final status = decoded['status']?.toString().toLowerCase();
      if (status != null && status.isNotEmpty && status != 'success') {
        return null;
      }
      final rawIsp = (decoded['isp'] ?? decoded['org'])?.toString() ?? '';
      final isp = cleanIspName(rawIsp);
      if (isp.isEmpty) return null;
      final rawCity = decoded['city']?.toString().trim();
      return NetworkIspInfo(
        ispName: isp,
        city: (rawCity != null && rawCity.isNotEmpty) ? rawCity : null,
      );
    } catch (_) {
      return null;
    }
  }
}

final networkConnectionServiceProvider = Provider<NetworkConnectionService>(
  (ref) => ConnectivityPlusNetworkService(),
);

final connectionKindProvider = StreamProvider<ConnectionKind>((ref) async* {
  final service = ref.watch(networkConnectionServiceProvider);
  yield await service.checkConnection();
  yield* service.watchConnection();
});

final ispInfoServiceProvider = Provider<IspInfoService>(
  (ref) => IspInfoService(),
);
