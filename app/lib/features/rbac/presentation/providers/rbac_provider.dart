import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/rbac_repository.dart';
import '../../domain/entities/rbac_entity.dart';

class RbacState {
  final List<RoleAssignment> assignments;
  final bool isLoading;
  final String? error;

  const RbacState({
    this.assignments = const [],
    this.isLoading = false,
    this.error,
  });

  RbacState copyWith({
    List<RoleAssignment>? assignments,
    bool? isLoading,
    String? error,
  }) =>
      RbacState(
        assignments: assignments ?? this.assignments,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class RbacNotifier extends StateNotifier<RbacState> {
  final RbacRepository _repo;
  String? _resourceType;
  String? _resourceId;

  RbacNotifier(this._repo) : super(const RbacState());

  Future<void> load({
    required String resourceType,
    required String resourceId,
  }) async {
    _resourceType = resourceType;
    _resourceId = resourceId;
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.getRoleAssignments(
      resourceType: resourceType,
      resourceId: resourceId,
    );

    result.when(
      success: (assignments) =>
          state = state.copyWith(assignments: assignments, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  Future<bool> assignRole({
    required String userId,
    required PlatformRole role,
  }) async {
    if (_resourceType == null || _resourceId == null) return false;
    final result = await _repo.assignRole(
      userId: userId,
      role: role,
      resourceType: _resourceType!,
      resourceId: _resourceId!,
    );
    return result.when(
      success: (assignment) {
        state = state.copyWith(
          assignments: [assignment, ...state.assignments],
        );
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<void> removeRole(String assignmentId) async {
    final result = await _repo.removeRole(assignmentId);
    result.when(
      success: (_) {
        state = state.copyWith(
          assignments:
              state.assignments.where((a) => a.id != assignmentId).toList(),
        );
      },
      failure: (_) {},
    );
  }

  Future<void> updateRole(String assignmentId, PlatformRole newRole) async {
    final result = await _repo.updateRole(assignmentId, newRole);
    result.when(
      success: (_) {
        if (_resourceType != null && _resourceId != null) {
          load(resourceType: _resourceType!, resourceId: _resourceId!);
        }
      },
      failure: (_) {},
    );
  }
}

final rbacProvider =
    StateNotifierProvider<RbacNotifier, RbacState>((ref) {
  return RbacNotifier(ref.watch(rbacRepositoryProvider));
});
