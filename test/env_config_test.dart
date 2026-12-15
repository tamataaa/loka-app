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
}
