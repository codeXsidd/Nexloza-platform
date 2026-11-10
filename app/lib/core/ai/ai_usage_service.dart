import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/providers/supabase_provider.dart';
import '../../shared/models/result.dart';
import '../errors/failures.dart';

class AiUsageRecord {
  final String? id;
  final String organizationId;
  final String? projectId;
  final String? userId;
  final String provider;
  final String? model;
  final int? inputTokens;
  final int? outputTokens;
  final int requestCount;
  final bool successful;
  final int? latencyMs;
  final String? errorCategory;
  final DateTime timestamp;

  const AiUsageRecord({
    this.id,
    required this.organizationId,
    this.projectId,
    this.userId,
    required this.provider,
    this.model,
    this.inputTokens,
    this.outputTokens,
    this.requestCount = 1,
    required this.successful,
    this.latencyMs,
    this.errorCategory,
    required this.timestamp,
  });

  Map<String, dynamic> toInsertJson() => {
    'organization_id': organizationId,
    'project_id': projectId,
    'user_id': userId,
    'provider': provider,
    'model': model,
    'input_tokens': inputTokens,
    'output_tokens': outputTokens,
    'successful': successful,
    'latency_ms': latencyMs,
    'error_category': errorCategory,
  };
}

class AiUsageLimits {
  final int maxRequestsPerHour;
  final int maxRequestsPerDay;
  final int maxContextTokens;
  final int maxResponseTokens;
  final bool enabled;

  const AiUsageLimits({
    this.maxRequestsPerHour = 100,
    this.maxRequestsPerDay = 1000,
    this.maxContextTokens = 131072,
    this.maxResponseTokens = 131072,
    this.enabled = true,
  });

  factory AiUsageLimits.fromJson(Map<String, dynamic> json) {
    return AiUsageLimits(
      maxRequestsPerHour: json['max_requests_per_hour'] as int? ?? 100,
      maxRequestsPerDay: json['max_requests_per_day'] as int? ?? 1000,
      maxContextTokens: json['max_context_tokens'] as int? ?? 131072,
      maxResponseTokens: json['max_response_tokens'] as int? ?? 131072,
      enabled: json['ai_enabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'max_requests_per_hour': maxRequestsPerHour,
    'max_requests_per_day': maxRequestsPerDay,
    'max_context_tokens': maxContextTokens,
    'max_response_tokens': maxResponseTokens,
    'ai_enabled': enabled,
  };
}

class AiUsageSummary {
  final int totalRequests;
  final int successfulRequests;
  final int failedRequests;
  final int totalInputTokens;
  final int totalOutputTokens;
  final int averageLatencyMs;
  final String period;

  const AiUsageSummary({
    required this.totalRequests,
    required this.successfulRequests,
    required this.failedRequests,
    required this.totalInputTokens,
    required this.totalOutputTokens,
    required this.averageLatencyMs,
    required this.period,
  });

  factory AiUsageSummary.empty(String period) => AiUsageSummary(
    totalRequests: 0,
    successfulRequests: 0,
    failedRequests: 0,
    totalInputTokens: 0,
    totalOutputTokens: 0,
    averageLatencyMs: 0,
    period: period,
  );
}

class AiUsageService {
  final SupabaseClient _client;

  AiUsageService(this._client);

  Future<Result<void>> trackUsage(AiUsageRecord record) async {
    try {
      await _client.from('ai_usage_logs').insert(record.toInsertJson());
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<AiUsageSummary>> getUsageSummary({
    required String organizationId,
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final now = DateTime.now();
      final start = from ?? now.subtract(const Duration(days: 30));
      final end = to ?? now;

      var query = _client
          .from('ai_usage_logs')
          .select()
          .eq('organization_id', organizationId)
          .gte('created_at', start.toIso8601String())
          .lte('created_at', end.toIso8601String());

      final response = await query;
      final rows = response as List;

      if (rows.isEmpty) {
        return Result.success(
          AiUsageSummary.empty(
            '${start.toIso8601String()} to ${end.toIso8601String()}',
          ),
        );
      }

      int total = rows.length;
      int successful = 0;
      int failed = 0;
      int totalInput = 0;
      int totalOutput = 0;
      int totalLatency = 0;
      int latencyCount = 0;

      for (final row in rows) {
        if (row['successful'] == true) {
          successful++;
        } else {
          failed++;
        }
        totalInput += (row['input_tokens'] as int?) ?? 0;
        totalOutput += (row['output_tokens'] as int?) ?? 0;
        final lat = row['latency_ms'] as int?;
        if (lat != null) {
          totalLatency += lat;
          latencyCount++;
        }
      }

      return Result.success(
        AiUsageSummary(
          totalRequests: total,
          successfulRequests: successful,
          failedRequests: failed,
          totalInputTokens: totalInput,
          totalOutputTokens: totalOutput,
          averageLatencyMs: latencyCount > 0 ? totalLatency ~/ latencyCount : 0,
          period: '${start.toIso8601String()} to ${end.toIso8601String()}',
        ),
      );
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<bool>> checkLimits({
    required String organizationId,
    required String userId,
  }) async {
    try {
      final limitsResult = await getLimits(organizationId: organizationId);
      AiUsageLimits? limits;
      limitsResult.when(success: (l) => limits = l, failure: (_) {});

      if (limits == null) return Result.success(true);
      if (!limits!.enabled) return Result.success(false);

      final now = DateTime.now();
      final hourAgo = now.subtract(const Duration(hours: 1));
      final dayAgo = now.subtract(const Duration(days: 1));

      final hourlyResponse = await _client
          .from('ai_usage_logs')
          .select('id')
          .eq('organization_id', organizationId)
          .gte('created_at', hourAgo.toIso8601String());
      final hourlyCount = (hourlyResponse as List).length;

      if (hourlyCount >= limits!.maxRequestsPerHour) {
        return Result.success(false);
      }

      final dailyResponse = await _client
          .from('ai_usage_logs')
          .select('id')
          .eq('organization_id', organizationId)
          .gte('created_at', dayAgo.toIso8601String());
      final dailyCount = (dailyResponse as List).length;

      if (dailyCount >= limits!.maxRequestsPerDay) {
        return Result.success(false);
      }

      return Result.success(true);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<AiUsageLimits>> getLimits({
    required String organizationId,
  }) async {
    try {
      final response = await _client
          .from('ai_usage_limits')
          .select()
          .eq('organization_id', organizationId)
          .maybeSingle();

      if (response == null) {
        return Result.success(const AiUsageLimits());
      }

      return Result.success(AiUsageLimits.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> updateLimits({
    required String organizationId,
    required AiUsageLimits limits,
  }) async {
    try {
      await _client.from('ai_usage_limits').upsert({
        'organization_id': organizationId,
        ...limits.toJson(),
        'updated_at': DateTime.now().toIso8601String(),
        'updated_by': _client.auth.currentUser?.id,
      });
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final aiUsageServiceProvider = Provider<AiUsageService>((ref) {
  return AiUsageService(ref.watch(supabaseClientProvider));
});
