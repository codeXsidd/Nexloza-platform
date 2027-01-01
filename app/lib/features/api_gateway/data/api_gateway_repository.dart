import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/api_gateway_entity.dart';

class ApiGatewayRepository {
  final SupabaseClient _client;

  ApiGatewayRepository(this._client);

  Future<Result<List<ApiEndpoint>>> getEndpoints({String? version}) async {
    try {
      var query = _client.from('api_endpoints').select();
      if (version != null) {
        query = query.eq('version', version);
      }
      final response = await query.order('path');
      final endpoints = (response as List)
          .map((e) => ApiEndpoint.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(endpoints);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<ApiUsageLog>>> getUsageLogs({
    required String apiKeyId,
    DateTime? from,
    DateTime? to,
    int limit = 100,
  }) async {
    try {
      var query = _client
          .from('api_usage_logs')
          .select()
          .eq('api_key_id', apiKeyId);

      if (from != null) {
        query = query.gte('created_at', from.toIso8601String());
      }
      if (to != null) {
        query = query.lte('created_at', to.toIso8601String());
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(limit);
      final logs = (response as List)
          .map((e) => ApiUsageLog.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(logs);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<Map<String, int>>> getRateLimitStatus(String apiKeyId) async {
    try {
      final now = DateTime.now();
      final minuteAgo = now.subtract(const Duration(minutes: 1));
      final dayStart = DateTime(now.year, now.month, now.day);

      final minuteCount = await _client
          .from('api_usage_logs')
          .select()
          .eq('api_key_id', apiKeyId)
          .gte('created_at', minuteAgo.toIso8601String())
          .count(CountOption.exact);

      final dayCount = await _client
          .from('api_usage_logs')
          .select()
          .eq('api_key_id', apiKeyId)
          .gte('created_at', dayStart.toIso8601String())
          .count(CountOption.exact);

      return Result.success({
        'requests_this_minute': minuteCount.count,
        'requests_today': dayCount.count,
      });
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final apiGatewayRepositoryProvider = Provider<ApiGatewayRepository>((ref) {
  return ApiGatewayRepository(ref.watch(supabaseClientProvider));
});
