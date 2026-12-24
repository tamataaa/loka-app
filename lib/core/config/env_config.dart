import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime configuration supplied via `--dart-define` or `.env` (via flutter_dotenv).
///
/// When `SUPABASE_URL` or `SUPABASE_PUBLISHABLE_KEY`/`SUPABASE_ANON_KEY` is omitted,
/// Loka automatically runs with the seeded Semarang mock repository so the app
/// works immediately (including in offline widget tests).
class EnvConfig {
  const EnvConfig._();

  static const String _defineSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
  );
  static const String _definePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _defineLegacyAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String _defineMlServiceUrl = String.fromEnvironment(
    'ML_SERVICE_URL',
  );
  static const String _defineMlApiBaseUrl = String.fromEnvironment(
    'ML_API_BASE_URL',
  );

  static String _readEnv(String key) {
    if (!dotenv.isInitialized) return '';
    return (dotenv.maybeGet(key) ?? '').trim();
  }

  static String _normalizeSupabaseUrl(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return '';
    cleaned = cleaned.replaceFirst(RegExp(r'/rest/v1/?$'), '');
    cleaned = cleaned.replaceFirst(RegExp(r'/+$'), '');
    return cleaned;
  }

  static String get supabaseUrl {
    final raw = _defineSupabaseUrl.trim().isNotEmpty
        ? _defineSupabaseUrl
        : _readEnv('SUPABASE_URL');
    return _normalizeSupabaseUrl(raw);
  }

  static String get supabasePublishableKey {
    if (_definePublishableKey.trim().isNotEmpty) {
      return _definePublishableKey.trim();
    }
    if (_defineLegacyAnonKey.trim().isNotEmpty) {
      return _defineLegacyAnonKey.trim();
    }
    final envPublishable = _readEnv('SUPABASE_PUBLISHABLE_KEY');
    if (envPublishable.isNotEmpty) return envPublishable;
    return _readEnv('SUPABASE_ANON_KEY');
  }

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// Base URL for the optional FastAPI ML backend (`ml_service/`).
  /// Priority:
  /// 1. `--dart-define=ML_SERVICE_URL` / `--dart-define=ML_API_BASE_URL`
  /// 2. `.env` `ML_SERVICE_URL` / `ML_API_BASE_URL`
  /// 3. Platform local default (`http://10.0.2.2:8000` on Android emulators,
  ///    `http://127.0.0.1:8000` on Web/desktop/iOS simulators).
  static String get mlServiceUrl {
    final candidates = [
      _defineMlServiceUrl,
      _defineMlApiBaseUrl,
      _readEnv('ML_SERVICE_URL'),
      _readEnv('ML_API_BASE_URL'),
    ];
    for (final candidate in candidates) {
      final normalized = candidate.trim().replaceFirst(RegExp(r'/+$'), '');
      if (normalized.isNotEmpty) {
        return normalized;
      }
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  /// Alias for [mlServiceUrl] preserved for backwards compatibility.
  static String get mlApiBaseUrl => mlServiceUrl;

  /// Default map focus: Simpang Lima, Kota Semarang.
  static const double defaultLatitude = -6.9932;
  static const double defaultLongitude = 110.4203;
  static const String defaultCityName = 'Kota Semarang';
}
