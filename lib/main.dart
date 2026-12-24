import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/app/app.dart';
import 'package:loka/core/config/env_config.dart';
import 'package:loka/core/ml/loka_ml_api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Allow running with --dart-define or offline fallback when .env is absent.
  }

  if (EnvConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  // Bangunkan backend ML (mis. Vercel serverless cold start) secara non-blocking.
  unawaited(LokaMlApiService().warmUp());

  runApp(const ProviderScope(child: LokaApp()));
}
