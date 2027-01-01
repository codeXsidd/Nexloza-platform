import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/providers/supabase_provider.dart';
import '../../shared/models/result.dart';
import '../errors/failures.dart';
import '../../features/ai_assistant/presentation/providers/ai_provider.dart';

class ByokKeyInfo {
  final String organizationId;
  final String provider;
  final bool isConfigured;
  final DateTime? lastValidatedAt;
  final AiProviderStatus status;
  final String? maskedKey;

  const ByokKeyInfo({
    required this.organizationId,
    required this.provider,
    required this.isConfigured,
    this.lastValidatedAt,
    required this.status,
    this.maskedKey,
  });

  factory ByokKeyInfo.notConfigured(String organizationId) => ByokKeyInfo(
    organizationId: organizationId,
    provider: 'grok',
    isConfigured: false,
    status: AiProviderStatus.notConfigured,
  );

  factory ByokKeyInfo.fromJson(Map<String, dynamic> json) {
    return ByokKeyInfo(
      organizationId: json['organization_id'] as String,
      provider: json['provider'] as String? ?? 'grok',
      isConfigured: json['is_configured'] as bool? ?? false,
      lastValidatedAt: json['validated_at'] != null
          ? DateTime.parse(json['validated_at'] as String)
          : null,
      status: _statusFromString(json['status'] as String? ?? 'not_configured'),
      maskedKey: json['key_hint'] as String?,
    );
  }

  static AiProviderStatus _statusFromString(String value) {
    final map = {
      'not_configured': AiProviderStatus.notConfigured,
      'validating': AiProviderStatus.validating,
      'active': AiProviderStatus.active,
      'invalid': AiProviderStatus.invalid,
      'rate_limited': AiProviderStatus.rateLimited,
      'unavailable': AiProviderStatus.unavailable,
      'error': AiProviderStatus.error,
    };
    return map[value] ?? AiProviderStatus.notConfigured;
  }
}

class ByokKeyService {
  final SupabaseClient _client;

  ByokKeyService(this._client);

  Future<Result<ByokKeyInfo>> saveApiKey({
    required String organizationId,
    required String provider,
    required String apiKey,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'ai-save-key',
        body: {
          'organization_id': organizationId,
          'provider': provider,
          'api_key': apiKey,
        },
      );

      if (response.status != 200) {
        final error = response.data is Map
            ? response.data['error'] as String? ?? 'Failed to save API key'
            : 'Failed to save API key';
        return Result.failure(ServerFailure(error));
      }

      final data = response.data as Map<String, dynamic>;
      return Result.success(ByokKeyInfo.fromJson(data));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<ByokKeyInfo>> validateApiKey({
    required String organizationId,
    required String provider,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'ai-validate-key',
        body: {'organization_id': organizationId, 'provider': provider},
      );

      if (response.status != 200) {
        final error = response.data is Map
            ? response.data['error'] as String? ?? 'Validation failed'
            : 'Validation failed';
        return Result.failure(ServerFailure(error));
      }

      final data = response.data as Map<String, dynamic>;
      return Result.success(ByokKeyInfo.fromJson(data));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> revokeApiKey({
    required String organizationId,
    required String provider,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'ai-revoke-key',
        body: {'organization_id': organizationId, 'provider': provider},
      );

      if (response.status != 200) {
        final error = response.data is Map
            ? response.data['error'] as String? ?? 'Revocation failed'
            : 'Revocation failed';
        return Result.failure(ServerFailure(error));
      }

      return Result.success(null);
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<ByokKeyInfo>> getKeyInfo({
    required String organizationId,
    required String provider,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'ai-key-info',
        body: {'organization_id': organizationId, 'provider': provider},
      );

      if (response.status != 200) {
        return Result.success(ByokKeyInfo.notConfigured(organizationId));
      }

      final data = response.data as Map<String, dynamic>;
      return Result.success(ByokKeyInfo.fromJson(data));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final byokKeyServiceProvider = Provider<ByokKeyService>((ref) {
  return ByokKeyService(ref.watch(supabaseClientProvider));
});
