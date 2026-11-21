import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/pipeline_repository.dart';
import '../../domain/entities/data_pipeline_entity.dart';

class PipelineState {
  final List<DataPipeline> pipelines;
  final bool isLoading;
  final String? error;

  const PipelineState({
    this.pipelines = const [],
    this.isLoading = false,
    this.error,
  });

  PipelineState copyWith({
    List<DataPipeline>? pipelines,
    bool? isLoading,
    String? error,
  }) =>
      PipelineState(
        pipelines: pipelines ?? this.pipelines,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class PipelineNotifier extends StateNotifier<PipelineState> {
  final PipelineRepository _repo;
  String? _projectId;

  PipelineNotifier(this._repo) : super(const PipelineState());

  Future<void> load(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, error: null);
    final result = await _repo.getPipelines(projectId: projectId);
    result.when(
      success: (pipelines) =>
          state = state.copyWith(pipelines: pipelines, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  Future<bool> create({required String name, String? description}) async {
    if (_projectId == null) return false;
    final result = await _repo.createPipeline(
      projectId: _projectId!,
      name: name,
      description: description,
    );
    return result.when(
      success: (p) {
        state = state.copyWith(pipelines: [p, ...state.pipelines]);
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<void> toggleStatus(String id) async {
    final pipeline = state.pipelines.firstWhere((p) => p.id == id);
    final newStatus =
        pipeline.status.isRunning ? PipelineStatus.paused : PipelineStatus.active;
    final result = await _repo.toggleStatus(id, newStatus);
    result.when(
      success: (_) {
        if (_projectId != null) load(_projectId!);
      },
      failure: (_) {},
    );
  }

  Future<void> delete(String id) async {
    final result = await _repo.deletePipeline(id);
    result.when(
      success: (_) {
        state = state.copyWith(
          pipelines: state.pipelines.where((p) => p.id != id).toList(),
        );
      },
      failure: (_) {},
    );
  }
}

final pipelineProvider =
    StateNotifierProvider<PipelineNotifier, PipelineState>((ref) {
  return PipelineNotifier(ref.watch(pipelineRepositoryProvider));
});
