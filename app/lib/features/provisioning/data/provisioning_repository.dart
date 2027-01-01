import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/provisioning_entity.dart';

class ProvisioningRepository {
  final SupabaseClient _client;
  ProvisioningRepository(this._client);

  Future<Result<List<ProvisioningRequest>>> getRequests({
    required String projectId,
    ProvisioningStatus? status,
  }) async {
    try {
      var query = _client
          .from('provisioning_requests')
          .select()
          .eq('project_id', projectId);
      if (status != null) query = query.eq('status', status.name);
      final response = await query.order('created_at', ascending: false);
      return Result.success(
        (response as List)
            .map((e) => ProvisioningRequest.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<ProvisioningRequest>> createRequest({
    required String projectId,
    required String deviceName,
    required String deviceType,
    ProvisioningMethod method = ProvisioningMethod.manual,
  }) async {
    try {
      final response = await _client
          .from('provisioning_requests')
          .insert({
            'project_id': projectId,
            'device_name': deviceName,
            'device_type': deviceType,
            'method': method.name,
          })
          .select()
          .single();
      return Result.success(ProvisioningRequest.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> approveRequest(String id) async {
    try {
      await _client
          .from('provisioning_requests')
          .update({
            'status': 'approved',
            'approved_at': DateTime.now().toIso8601String(),
            'approved_by': _client.auth.currentUser?.id,
          })
          .eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> rejectRequest(String id) async {
    try {
      await _client
          .from('provisioning_requests')
          .update({'status': 'rejected'})
          .eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<ProvisioningTemplate>>> getTemplates({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('provisioning_templates')
          .select()
          .eq('project_id', projectId)
          .order('created_at', ascending: false);
      return Result.success(
        (response as List)
            .map(
              (e) => ProvisioningTemplate.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      );
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<ProvisioningTemplate>> createTemplate({
    required String projectId,
    required String name,
    required String deviceType,
    bool autoApprove = false,
  }) async {
    try {
      final response = await _client
          .from('provisioning_templates')
          .insert({
            'project_id': projectId,
            'name': name,
            'device_type': deviceType,
            'auto_approve': autoApprove,
          })
          .select()
          .single();
      return Result.success(ProvisioningTemplate.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deleteTemplate(String id) async {
    try {
      await _client.from('provisioning_templates').delete().eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final provisioningRepositoryProvider = Provider<ProvisioningRepository>((ref) {
  return ProvisioningRepository(ref.watch(supabaseClientProvider));
});
