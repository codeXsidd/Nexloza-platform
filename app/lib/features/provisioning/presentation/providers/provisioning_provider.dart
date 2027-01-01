import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/provisioning_repository.dart';
import '../../domain/entities/provisioning_entity.dart';

class ProvisioningState {
  final List<ProvisioningRequest> requests;
  final List<ProvisioningTemplate> templates;
  final bool isLoading;
  final String? error;

  const ProvisioningState({
    this.requests = const [],
    this.templates = const [],
    this.isLoading = false,
    this.error,
  });

  ProvisioningState copyWith({
    List<ProvisioningRequest>? requests,
    List<ProvisioningTemplate>? templates,
    bool? isLoading,
    String? error,
  }) => ProvisioningState(
    requests: requests ?? this.requests,
    templates: templates ?? this.templates,
    isLoading: isLoading ?? this.isLoading,
    error: error,
  );
}

class ProvisioningNotifier extends StateNotifier<ProvisioningState> {
  final ProvisioningRepository _repo;
  String? _projectId;
  ProvisioningNotifier(this._repo) : super(const ProvisioningState());

  Future<void> load(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true);
    final results = await Future.wait([
      _repo.getRequests(projectId: projectId),
      _repo.getTemplates(projectId: projectId),
    ]);
    (results[0] as dynamic).when(
      success: (r) {
        (results[1] as dynamic).when(
          success: (t) => state = state.copyWith(
            requests: r as List<ProvisioningRequest>,
            templates: t as List<ProvisioningTemplate>,
            isLoading: false,
          ),
          failure: (f) => state = state.copyWith(
            requests: r as List<ProvisioningRequest>,
            isLoading: false,
          ),
        );
      },
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  Future<void> approve(String id) async {
    await _repo.approveRequest(id);
    if (_projectId != null) load(_projectId!);
  }

  Future<void> reject(String id) async {
    await _repo.rejectRequest(id);
    if (_projectId != null) load(_projectId!);
  }

  Future<void> createTemplate({
    required String name,
    required String deviceType,
    bool autoApprove = false,
  }) async {
    if (_projectId == null) return;
    final result = await _repo.createTemplate(
      projectId: _projectId!,
      name: name,
      deviceType: deviceType,
      autoApprove: autoApprove,
    );
    result.when(
      success: (t) =>
          state = state.copyWith(templates: [t, ...state.templates]),
      failure: (_) {},
    );
  }

  Future<void> deleteTemplate(String id) async {
    await _repo.deleteTemplate(id);
    state = state.copyWith(
      templates: state.templates.where((t) => t.id != id).toList(),
    );
  }
}

final provisioningProvider =
    StateNotifierProvider<ProvisioningNotifier, ProvisioningState>((ref) {
      return ProvisioningNotifier(ref.watch(provisioningRepositoryProvider));
    });
