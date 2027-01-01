import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/firmware_entity.dart';

class FirmwareRepository {
  final SupabaseClient _client;

  FirmwareRepository(this._client);

  Future<Result<List<FirmwareVersion>>> getVersions({
    required String projectId,
    String? deviceType,
  }) async {
    try {
      var query = _client
          .from('firmware_versions')
          .select()
          .eq('project_id', projectId);

      if (deviceType != null) {
        query = query.eq('device_type', deviceType);
      }

      final response = await query.order('created_at', ascending: false);
      final versions = (response as List)
          .map((e) => FirmwareVersion.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(versions);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<FirmwareVersion>> createVersion({
    required String projectId,
    required String deviceType,
    required String version,
    String? description,
    String? fileUrl,
    String? fileHash,
    int? fileSize,
    bool isStable = false,
  }) async {
    try {
      final response = await _client
          .from('firmware_versions')
          .insert({
            'project_id': projectId,
            'device_type': deviceType,
            'version': version,
            'description': description,
            'file_url': fileUrl,
            'file_hash': fileHash,
            'file_size': fileSize,
            'is_stable': isStable,
          })
          .select()
          .single();
      return Result.success(FirmwareVersion.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> markStable(String versionId, bool stable) async {
    try {
      await _client
          .from('firmware_versions')
          .update({'is_stable': stable})
          .eq('id', versionId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deleteVersion(String versionId) async {
    try {
      await _client.from('firmware_versions').delete().eq('id', versionId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<OtaDeployment>>> getDeployments({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('ota_deployments')
          .select('*, firmware_versions!inner(*)')
          .eq('firmware_versions.project_id', projectId)
          .order('created_at', ascending: false);

      final deployments = (response as List)
          .map((e) => OtaDeployment.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(deployments);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<OtaDeployment>> createDeployment({
    required String firmwareVersionId,
    String? deviceId,
    String? deviceGroupId,
  }) async {
    try {
      final response = await _client
          .from('ota_deployments')
          .insert({
            'firmware_version_id': firmwareVersionId,
            'device_id': deviceId,
            'device_group_id': deviceGroupId,
            'status': 'pending',
          })
          .select('*, firmware_versions(*)')
          .single();
      return Result.success(OtaDeployment.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final firmwareRepositoryProvider = Provider<FirmwareRepository>((ref) {
  return FirmwareRepository(ref.watch(supabaseClientProvider));
});
