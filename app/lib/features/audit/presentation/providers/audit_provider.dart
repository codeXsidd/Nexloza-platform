import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/audit_repository.dart';
import '../../domain/entities/audit_log_entity.dart';

class AuditState {
  final List<AuditLogEntry> logs;
  final bool isLoading;
  final bool hasMore;
  final int page;
  final AuditAction? filterAction;
  final AuditResourceType? filterResourceType;
  final String? error;

  const AuditState({
    this.logs = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.page = 0,
    this.filterAction,
    this.filterResourceType,
    this.error,
  });

  AuditState copyWith({
    List<AuditLogEntry>? logs,
    bool? isLoading,
    bool? hasMore,
    int? page,
    AuditAction? filterAction,
    AuditResourceType? filterResourceType,
    String? error,
    bool clearActionFilter = false,
    bool clearResourceFilter = false,
  }) =>
      AuditState(
        logs: logs ?? this.logs,
        isLoading: isLoading ?? this.isLoading,
        hasMore: hasMore ?? this.hasMore,
        page: page ?? this.page,
        filterAction:
            clearActionFilter ? null : (filterAction ?? this.filterAction),
        filterResourceType: clearResourceFilter
            ? null
            : (filterResourceType ?? this.filterResourceType),
        error: error,
      );
}

class AuditNotifier extends StateNotifier<AuditState> {
  final AuditRepository _repo;
  String? _projectId;

  AuditNotifier(this._repo) : super(const AuditState());

  Future<void> loadLogs(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, page: 0, error: null);

    final result = await _repo.getLogs(
      projectId: projectId,
      action: state.filterAction,
      resourceType: state.filterResourceType,
    );

    result.when(
      success: (logs) => state = state.copyWith(
        logs: logs,
        isLoading: false,
        hasMore: logs.length >= 50,
      ),
      failure: (f) => state = state.copyWith(
        isLoading: false,
        error: f.message,
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore || _projectId == null) return;

    final nextPage = state.page + 1;
    state = state.copyWith(isLoading: true);

    final result = await _repo.getLogs(
      projectId: _projectId!,
      action: state.filterAction,
      resourceType: state.filterResourceType,
      page: nextPage,
    );

    result.when(
      success: (logs) => state = state.copyWith(
        logs: [...state.logs, ...logs],
        isLoading: false,
        hasMore: logs.length >= 50,
        page: nextPage,
      ),
      failure: (f) => state = state.copyWith(isLoading: false),
    );
  }

  void setActionFilter(AuditAction? action) {
    state = state.copyWith(
      filterAction: action,
      clearActionFilter: action == null,
    );
    if (_projectId != null) loadLogs(_projectId!);
  }

  void setResourceFilter(AuditResourceType? type) {
    state = state.copyWith(
      filterResourceType: type,
      clearResourceFilter: type == null,
    );
    if (_projectId != null) loadLogs(_projectId!);
  }

  void clearFilters() {
    state = state.copyWith(
      clearActionFilter: true,
      clearResourceFilter: true,
    );
    if (_projectId != null) loadLogs(_projectId!);
  }
}

final auditProvider =
    StateNotifierProvider<AuditNotifier, AuditState>((ref) {
  return AuditNotifier(ref.watch(auditRepositoryProvider));
});
