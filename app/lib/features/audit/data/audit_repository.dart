import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/audit_log_entity.dart';

class AuditRepository {
  final SupabaseClient _client;

  AuditRepository(this._client);

  Future<Result<List<AuditLogEntry>>> getLogs({
    String? projectId,
    AuditAction? action,
    AuditResourceType? resourceType,
    int page = 0,
    int pageSize = 50,
  }) async {
    try {
      var query = _client
          .from('audit_logs')
          .select('*, profiles(full_name)');

      if (projectId != null) {
        query = query.eq('project_id', projectId);
      }
      if (action != null) {
        query = query.eq('action', action.name);
      }
      if (resourceType != null) {
        query = query.eq('resource_type', resourceType.name);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      final logs = (response as List)
          .map((e) => AuditLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(logs);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> writeLog({
    required String action,
    required String resourceType,
    String? projectId,
    String? resourceId,
    Map<String, dynamic>? details,
  }) async {
    try {
      await _client.from('audit_logs').insert({
        'user_id': _client.auth.currentUser?.id,
        'project_id': projectId,
        'action': action,
        'resource_type': resourceType,
        'resource_id': resourceId,
        'details': details ?? {},
      });
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  return AuditRepository(ref.watch(supabaseClientProvider));
});
