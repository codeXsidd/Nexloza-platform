import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firmware_repository.dart';
import '../../domain/entities/firmware_entity.dart';

class FirmwareState {
  final List<FirmwareVersion> versions;
  final List<OtaDeployment> deployments;
  final bool isLoading;
  final String? error;

  const FirmwareState({
    this.versions = const [],
    this.deployments = const [],
    this.isLoading = false,
    this.error,
  });

  FirmwareState copyWith({
    List<FirmwareVersion>? versions,
    List<OtaDeployment>? deployments,
    bool? isLoading,
    String? error,
  }) =>
      FirmwareState(
        versions: versions ?? this.versions,
        deployments: deployments ?? this.deployments,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class FirmwareNotifier extends StateNotifier<FirmwareState> {
  final FirmwareRepository _repo;
  String? _projectId;

  FirmwareNotifier(this._repo) : super(const FirmwareState());

  Future<void> load(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, error: null);

    final results = await Future.wait([
      _repo.getVersions(projectId: projectId),
      _repo.getDeployments(projectId: projectId),
    ]);

    final versionsResult = results[0] as dynamic;
    final deploymentsResult = results[1] as dynamic;

    versionsResult.when(
      success: (versions) {
        deploymentsResult.when(
          success: (deployments) {
            state = state.copyWith(
              versions: versions as List<FirmwareVersion>,
              deployments: deployments as List<OtaDeployment>,
              isLoading: false,
            );
          },
          failure: (f) => state = state.copyWith(
            versions: versions as List<FirmwareVersion>,
            isLoading: false,
          ),
        );
      },
      failure: (f) => state = state.copyWith(
        isLoading: false,
        error: f.message,
      ),
    );
  }

  Future<bool> createVersion({
    required String deviceType,
    required String version,
    String? description,
    bool isStable = false,
  }) async {
    if (_projectId == null) return false;
    final result = await _repo.createVersion(
      projectId: _projectId!,
      deviceType: deviceType,
      version: version,
      description: description,
      isStable: isStable,
    );
    return result.when(
      success: (v) {
        state = state.copyWith(versions: [v, ...state.versions]);
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<bool> deployToDevice({
    required String firmwareVersionId,
    required String deviceId,
  }) async {
    final result = await _repo.createDeployment(
      firmwareVersionId: firmwareVersionId,
      deviceId: deviceId,
    );
    return result.when(
      success: (d) {
        state = state.copyWith(deployments: [d, ...state.deployments]);
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<bool> deployToGroup({
    required String firmwareVersionId,
    required String groupId,
  }) async {
    final result = await _repo.createDeployment(
      firmwareVersionId: firmwareVersionId,
      deviceGroupId: groupId,
    );
    return result.when(
      success: (d) {
        state = state.copyWith(deployments: [d, ...state.deployments]);
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<void> toggleStable(String versionId, bool stable) async {
    final result = await _repo.markStable(versionId, stable);
    result.when(
      success: (_) {
        final updated = state.versions.map((v) {
          if (v.id == versionId) {
            return FirmwareVersion(
              id: v.id,
              projectId: v.projectId,
              deviceType: v.deviceType,
              version: v.version,
              description: v.description,
              fileUrl: v.fileUrl,
              fileHash: v.fileHash,
              fileSize: v.fileSize,
              isStable: stable,
              createdAt: v.createdAt,
            );
          }
          return v;
        }).toList();
        state = state.copyWith(versions: updated);
      },
      failure: (_) {},
    );
  }

  Future<void> deleteVersion(String versionId) async {
    final result = await _repo.deleteVersion(versionId);
    result.when(
      success: (_) {
        state = state.copyWith(
          versions: state.versions.where((v) => v.id != versionId).toList(),
        );
      },
      failure: (_) {},
    );
  }
}

final firmwareProvider =
    StateNotifierProvider<FirmwareNotifier, FirmwareState>((ref) {
  return FirmwareNotifier(ref.watch(firmwareRepositoryProvider));
});
