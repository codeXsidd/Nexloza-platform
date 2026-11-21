import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/data_pipeline_entity.dart';

class PipelineRepository {
  final SupabaseClient _client;

  PipelineRepository(this._client);

  Future<Result<List<DataPipeline>>> getPipelines({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('data_pipelines')
          .select()
          .eq('project_id', projectId)
          .order('created_at', ascending: false);

      final pipelines = (response as List)
          .map((e) => DataPipeline.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(pipelines);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<DataPipeline>> createPipeline({
    required String projectId,
    required String name,
    String? description,
  }) async {
    try {
      final response = await _client
          .from('data_pipelines')
          .insert({
            'project_id': projectId,
            'name': name,
            'description': description,
            'status': 'draft',
            'stages': [],
          })
          .select()
          .single();
      return Result.success(DataPipeline.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<DataPipeline>> updatePipeline(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await _client
          .from('data_pipelines')
          .update(updates)
          .eq('id', id)
          .select()
          .single();
      return Result.success(DataPipeline.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deletePipeline(String id) async {
    try {
      await _client.from('data_pipelines').delete().eq('id', id);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<DataPipeline>> toggleStatus(
    String id,
    PipelineStatus status,
  ) async {
    return updatePipeline(id, {'status': status.name});
  }
}

final pipelineRepositoryProvider = Provider<PipelineRepository>((ref) {
  return PipelineRepository(ref.watch(supabaseClientProvider));
});
