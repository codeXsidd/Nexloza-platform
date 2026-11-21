import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/usage_entity.dart';

class UsageRepository {
  final SupabaseClient _client;

  UsageRepository(this._client);

  Future<Result<UsageSummary>> getUsageSummary({
    required String organizationId,
    required UsagePeriod period,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final response = await _client
          .from('usage_records')
          .select()
          .eq('organization_id', organizationId)
          .eq('period', period.name)
          .gte('period_start', from.toIso8601String())
          .lte('period_end', to.toIso8601String())
          .order('period_start', ascending: false);

      final records = (response as List)
          .map((e) => UsageRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(UsageSummary(
        organizationId: organizationId,
        records: records,
      ));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<UsageRecord>>> getUsageHistory({
    required String organizationId,
    required UsageMetric metric,
    required UsagePeriod period,
  }) async {
    try {
      final response = await _client
          .from('usage_records')
          .select()
          .eq('organization_id', organizationId)
          .eq('metric', metric.name)
          .eq('period', period.name)
          .order('period_start', ascending: false)
          .limit(100);

      final records = (response as List)
          .map((e) => UsageRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(records);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final usageRepositoryProvider = Provider<UsageRepository>((ref) {
  return UsageRepository(ref.watch(supabaseClientProvider));
});
