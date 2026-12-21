import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/explore/presentation/providers/cafe_repository_provider.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(isSupabaseActiveProvider)) {
    return SupabaseAuthRepository(Supabase.instance.client);
  }
  final mock = MockAuthRepository();
  ref.onDispose(mock.dispose);
  return mock;
});

final authUserStreamProvider = StreamProvider<LokaUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.authStateChanges();
});

final currentUserProvider = Provider<LokaUser?>((ref) {
  final asyncUser = ref.watch(authUserStreamProvider);
  return asyncUser.valueOrNull ?? ref.watch(authRepositoryProvider).currentUser;
});
