import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/rbac_entity.dart';

class RbacRepository {
  final SupabaseClient _client;

  RbacRepository(this._client);

  Future<Result<List<RoleAssignment>>> getRoleAssignments({
    required String resourceType,
    required String resourceId,
  }) async {
    try {
      final response = await _client
          .from('role_assignments')
          .select('*, profiles(full_name, email)')
          .eq('resource_type', resourceType)
          .eq('resource_id', resourceId)
          .order('granted_at', ascending: false);

      final assignments = (response as List)
          .map((e) => RoleAssignment.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(assignments);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<RoleAssignment>> assignRole({
    required String userId,
    required PlatformRole role,
    required String resourceType,
    required String resourceId,
  }) async {
    try {
      final response = await _client
          .from('role_assignments')
          .insert({
            'user_id': userId,
            'role': role.name,
            'resource_type': resourceType,
            'resource_id': resourceId,
            'granted_by': _client.auth.currentUser?.id,
          })
          .select('*, profiles(full_name, email)')
          .single();
      return Result.success(RoleAssignment.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> removeRole(String assignmentId) async {
    try {
      await _client.from('role_assignments').delete().eq('id', assignmentId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> updateRole(
    String assignmentId,
    PlatformRole newRole,
  ) async {
    try {
      await _client
          .from('role_assignments')
          .update({'role': newRole.name})
          .eq('id', assignmentId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final rbacRepositoryProvider = Provider<RbacRepository>((ref) {
  return RbacRepository(ref.watch(supabaseClientProvider));
});
