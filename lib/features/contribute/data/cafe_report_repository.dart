import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/contribute/domain/cafe_report_input.dart';
import 'package:loka/features/explore/presentation/providers/cafe_repository_provider.dart';

abstract class CafeReportRepository {
  Future<void> submitReport({
    required CafeReportInput input,
    required LokaUser user,
  });
}

class SupabaseCafeReportRepository implements CafeReportRepository {
  SupabaseCafeReportRepository(this._client, this._authRepository);

  final SupabaseClient _client;
  final AuthRepository _authRepository;

  @override
  Future<void> submitReport({
    required CafeReportInput input,
    required LokaUser user,
  }) async {
    await _authRepository.ensureProfileExists(user);
    final trimmedNote = input.note?.trim();
    final trimmedIsp = input.ispName?.trim();
    await _client.from('cafe_reports').insert({
      'cafe_id': input.cafeId,
      'user_id': user.id,
      'reporter_name': user.displayName,
      'wifi_down_mbps': input.wifiDownMbps,
      'wifi_up_mbps': input.wifiUpMbps,
      'outlet_availability': input.outletAvailability?.dbValue,
      'noise_level': input.noiseLevel?.dbValue,
      'isp_name': (trimmedIsp != null && trimmedIsp.isNotEmpty)
          ? trimmedIsp
          : null,
      'note': (trimmedNote != null && trimmedNote.isNotEmpty)
          ? trimmedNote
          : null,
    });
  }
}

class MockCafeReportRepository implements CafeReportRepository {
  final List<({CafeReportInput input, LokaUser user})> submittedReports = [];

  @override
  Future<void> submitReport({
    required CafeReportInput input,
    required LokaUser user,
  }) async {
    submittedReports.add((input: input, user: user));
  }
}

final cafeReportRepositoryProvider = Provider<CafeReportRepository>((ref) {
  if (ref.watch(isSupabaseActiveProvider)) {
    return SupabaseCafeReportRepository(
      Supabase.instance.client,
      ref.watch(authRepositoryProvider),
    );
  }
  return MockCafeReportRepository();
});
