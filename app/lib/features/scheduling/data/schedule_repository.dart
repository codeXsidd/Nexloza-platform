import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/schedule_entity.dart';

class ScheduleRepository {
  final SupabaseClient _client;

  ScheduleRepository(this._client);

  Future<Result<List<ScheduledTask>>> getSchedules({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('scheduled_tasks')
          .select()
          .eq('project_id', projectId)
          .order('created_at', ascending: false);

      final schedules = (response as List)
          .map((e) => ScheduledTask.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(schedules);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<ScheduledTask>> createSchedule({
    required String projectId,
    required String name,
    String? description,
    required ScheduleFrequency frequency,
    String? cronExpression,
    DateTime? nextRunAt,
    required String taskType,
    Map<String, dynamic>? taskConfig,
  }) async {
    try {
      final response = await _client
          .from('scheduled_tasks')
          .insert({
            'project_id': projectId,
            'name': name,
            'description': description,
            'frequency': frequency.name,
            'cron_expression': cronExpression,
            'next_run_at': nextRunAt?.toIso8601String(),
            'task_type': taskType,
            'task_config': taskConfig ?? {},
          })
          .select()
          .single();
      return Result.success(ScheduledTask.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> updateSchedule(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _client.from('scheduled_tasks').update(updates).eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deleteSchedule(String id) async {
    try {
      await _client.from('scheduled_tasks').delete().eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> toggleStatus(String id, ScheduleStatus status) async {
    try {
      await _client
          .from('scheduled_tasks')
          .update({'status': status.name})
          .eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<ScheduleExecution>>> getExecutions({
    required String scheduleId,
    int limit = 50,
  }) async {
    try {
      final response = await _client
          .from('schedule_executions')
          .select()
          .eq('schedule_id', scheduleId)
          .order('executed_at', ascending: false)
          .limit(limit);

      final executions = (response as List)
          .map((e) => ScheduleExecution.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(executions);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  return ScheduleRepository(ref.watch(supabaseClientProvider));
});
