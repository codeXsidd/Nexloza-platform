import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/schedule_repository.dart';
import '../../domain/entities/schedule_entity.dart';

class ScheduleState {
  final List<ScheduledTask> schedules;
  final List<ScheduleExecution> executions;
  final bool isLoading;
  final String? error;

  const ScheduleState({
    this.schedules = const [],
    this.executions = const [],
    this.isLoading = false,
    this.error,
  });

  ScheduleState copyWith({
    List<ScheduledTask>? schedules,
    List<ScheduleExecution>? executions,
    bool? isLoading,
    String? error,
  }) =>
      ScheduleState(
        schedules: schedules ?? this.schedules,
        executions: executions ?? this.executions,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class ScheduleNotifier extends StateNotifier<ScheduleState> {
  final ScheduleRepository _repo;
  String? _projectId;

  ScheduleNotifier(this._repo) : super(const ScheduleState());

  Future<void> load(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.getSchedules(projectId: projectId);
    result.when(
      success: (schedules) =>
          state = state.copyWith(schedules: schedules, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  Future<bool> create({
    required String name,
    String? description,
    required ScheduleFrequency frequency,
    String? cronExpression,
    required String taskType,
  }) async {
    if (_projectId == null) return false;

    final result = await _repo.createSchedule(
      projectId: _projectId!,
      name: name,
      description: description,
      frequency: frequency,
      cronExpression: cronExpression,
      taskType: taskType,
    );

    return result.when(
      success: (task) {
        state = state.copyWith(schedules: [task, ...state.schedules]);
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<void> delete(String id) async {
    final result = await _repo.deleteSchedule(id);
    result.when(
      success: (_) {
        state = state.copyWith(
          schedules: state.schedules.where((s) => s.id != id).toList(),
        );
      },
      failure: (_) {},
    );
  }

  Future<void> toggleStatus(String id, bool active) async {
    final newStatus = active ? ScheduleStatus.active : ScheduleStatus.paused;
    final result = await _repo.toggleStatus(id, newStatus);
    result.when(
      success: (_) {
        final updated = state.schedules.map((s) {
          if (s.id == id) {
            return ScheduledTask(
              id: s.id,
              projectId: s.projectId,
              name: s.name,
              description: s.description,
              frequency: s.frequency,
              cronExpression: s.cronExpression,
              nextRunAt: s.nextRunAt,
              lastRunAt: s.lastRunAt,
              status: newStatus,
              taskType: s.taskType,
              taskConfig: s.taskConfig,
              createdAt: s.createdAt,
            );
          }
          return s;
        }).toList();
        state = state.copyWith(schedules: updated);
      },
      failure: (_) {},
    );
  }

  Future<void> loadExecutions(String scheduleId) async {
    final result = await _repo.getExecutions(scheduleId: scheduleId);
    result.when(
      success: (executions) =>
          state = state.copyWith(executions: executions),
      failure: (_) {},
    );
  }
}

final scheduleProvider =
    StateNotifierProvider<ScheduleNotifier, ScheduleState>((ref) {
  return ScheduleNotifier(ref.watch(scheduleRepositoryProvider));
});
