import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/core/config/env_config.dart';
import 'package:loka/features/explore/data/mock_cafe_repository.dart';
import 'package:loka/features/explore/data/supabase_cafe_repository.dart';
import 'package:loka/features/explore/domain/cafe_repository.dart';

final isSupabaseActiveProvider = Provider<bool>(
  (ref) => EnvConfig.isSupabaseConfigured,
);

final cafeRepositoryProvider = Provider<CafeRepository>((ref) {
  if (ref.watch(isSupabaseActiveProvider)) {
    return SupabaseCafeRepository(Supabase.instance.client);
  }
  return MockCafeRepository();
});
