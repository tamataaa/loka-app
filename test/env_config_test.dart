import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loka/core/config/env_config.dart';

void main() {
  tearDown(() {
    dotenv.clean();
  });

  test('EnvConfig reads .env and normalizes trailing /rest/v1/ path', () {
    dotenv.loadFromString(
      envString: '''
SUPABASE_URL= https://example.supabase.co/rest/v1/
SUPABASE_ANON_KEY= sb_publishable_test_key
''',
    );

    expect(EnvConfig.supabaseUrl, 'https://example.supabase.co');
    expect(EnvConfig.supabasePublishableKey, 'sb_publishable_test_key');
    expect(EnvConfig.isSupabaseConfigured, isTrue);
  });

  test('EnvConfig falls back to unconfigured when keys are empty', () {
    dotenv.loadFromString(envString: 'SUPABASE_URL=\nSUPABASE_ANON_KEY=');

    expect(EnvConfig.isSupabaseConfigured, isFalse);
  });

  test('EnvConfig reads ML_SERVICE_URL and trims trailing slashes', () {
    dotenv.loadFromString(
      envString: 'ML_SERVICE_URL= https://loka-ml-service.onrender.com/// ',
    );

    expect(EnvConfig.mlServiceUrl, 'https://loka-ml-service.onrender.com');
    expect(EnvConfig.mlApiBaseUrl, 'https://loka-ml-service.onrender.com');
  });

  test('EnvConfig falls back to legacy ML_API_BASE_URL', () {
    dotenv.loadFromString(envString: 'ML_API_BASE_URL=http://192.168.1.10:8000/');

    expect(EnvConfig.mlServiceUrl, 'http://192.168.1.10:8000');
  });
}
