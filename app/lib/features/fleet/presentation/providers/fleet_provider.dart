import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/fleet_repository.dart';
import '../../domain/entities/device_group_entity.dart';

class FleetState {
  final List<DeviceGroup> groups;
  final FleetHealthSummary? healthSummary;
  final List<DeviceLocation> deviceLocations;
  final List<GeofenceZone> geofenceZones;
  final bool isLoading;
  final String? error;

  const FleetState({
    this.groups = const [],
    this.healthSummary,
    this.deviceLocations = const [],
    this.geofenceZones = const [],
    this.isLoading = false,
    this.error,
  });

  FleetState copyWith({
    List<DeviceGroup>? groups,
    FleetHealthSummary? healthSummary,
    List<DeviceLocation>? deviceLocations,
    List<GeofenceZone>? geofenceZones,
    bool? isLoading,
    String? error,
  }) =>
      FleetState(
        groups: groups ?? this.groups,
        healthSummary: healthSummary ?? this.healthSummary,
        deviceLocations: deviceLocations ?? this.deviceLocations,
        geofenceZones: geofenceZones ?? this.geofenceZones,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class FleetNotifier extends StateNotifier<FleetState> {
  final FleetRepository _repo;
  String? _projectId;

  FleetNotifier(this._repo) : super(const FleetState());

  Future<void> loadFleet(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, error: null);

    final groupsResult = await _repo.getGroups(projectId: projectId);
    final healthResult = await _repo.getFleetHealth(projectId: projectId);
    final locationsResult =
        await _repo.getDeviceLocations(projectId: projectId);
    final zonesResult = await _repo.getGeofenceZones(projectId: projectId);

    state = state.copyWith(
      groups: groupsResult.when(success: (g) => g, failure: (_) => []),
      healthSummary: healthResult.when(success: (h) => h, failure: (_) => null),
      deviceLocations:
          locationsResult.when(success: (l) => l, failure: (_) => []),
      geofenceZones: zonesResult.when(success: (z) => z, failure: (_) => []),
      isLoading: false,
    );
  }

  Future<DeviceGroup?> createGroup({
    required String name,
    String? description,
  }) async {
    if (_projectId == null) return null;
    final result = await _repo.createGroup(
      projectId: _projectId!,
      name: name,
      description: description,
    );
    return result.when(
      success: (group) {
        state = state.copyWith(groups: [...state.groups, group]);
        _refreshHealth();
        return group;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return null;
      },
    );
  }

  Future<bool> updateGroup({
    required String groupId,
    String? name,
    String? description,
  }) async {
    final result = await _repo.updateGroup(
      groupId: groupId,
      name: name,
      description: description,
    );
    return result.when(
      success: (_) {
        _refreshGroups();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<bool> deleteGroup(String groupId) async {
    final result = await _repo.deleteGroup(groupId);
    return result.when(
      success: (_) {
        state = state.copyWith(
          groups: state.groups.where((g) => g.id != groupId).toList(),
        );
        _refreshHealth();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<bool> addDeviceToGroup({
    required String groupId,
    required String deviceId,
  }) async {
    final result = await _repo.addDeviceToGroup(
      groupId: groupId,
      deviceId: deviceId,
    );
    return result.when(
      success: (_) {
        _refreshGroups();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<bool> removeDeviceFromGroup({
    required String groupId,
    required String deviceId,
  }) async {
    final result = await _repo.removeDeviceFromGroup(
      groupId: groupId,
      deviceId: deviceId,
    );
    return result.when(
      success: (_) {
        _refreshGroups();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<bool> addDevicesToGroup({
    required String groupId,
    required List<String> deviceIds,
  }) async {
    final result = await _repo.addDevicesToGroup(
      groupId: groupId,
      deviceIds: deviceIds,
    );
    return result.when(
      success: (_) {
        _refreshGroups();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<GeofenceZone?> createGeofenceZone({
    required String name,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
  }) async {
    if (_projectId == null) return null;
    final result = await _repo.createGeofenceZone(
      projectId: _projectId!,
      name: name,
      centerLatitude: centerLatitude,
      centerLongitude: centerLongitude,
      radiusMeters: radiusMeters,
    );
    return result.when(
      success: (zone) {
        state = state.copyWith(
          geofenceZones: [...state.geofenceZones, zone],
        );
        return zone;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return null;
      },
    );
  }

  Future<bool> deleteGeofenceZone(String zoneId) async {
    final result = await _repo.deleteGeofenceZone(zoneId);
    return result.when(
      success: (_) {
        state = state.copyWith(
          geofenceZones:
              state.geofenceZones.where((z) => z.id != zoneId).toList(),
        );
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<List<Map<String, dynamic>>?> exportTelemetry({
    String? deviceId,
    DateTime? from,
    DateTime? to,
  }) async {
    if (_projectId == null) return null;
    final result = await _repo.exportTelemetry(
      projectId: _projectId!,
      deviceId: deviceId,
      from: from,
      to: to,
    );
    return result.when(
      success: (data) => data,
      failure: (f) {
        state = state.copyWith(error: f.message);
        return null;
      },
    );
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  Future<void> _refreshGroups() async {
    if (_projectId == null) return;
    final result = await _repo.getGroups(projectId: _projectId!);
    result.when(
      success: (groups) => state = state.copyWith(groups: groups),
      failure: (_) {},
    );
  }

  Future<void> _refreshHealth() async {
    if (_projectId == null) return;
    final result = await _repo.getFleetHealth(projectId: _projectId!);
    result.when(
      success: (h) => state = state.copyWith(healthSummary: h),
      failure: (_) {},
    );
  }
}

final fleetProvider =
    StateNotifierProvider<FleetNotifier, FleetState>((ref) {
  return FleetNotifier(ref.watch(fleetRepositoryProvider));
});

final fleetGroupDetailProvider =
    FutureProvider.family<DeviceGroup?, String>((ref, groupId) async {
  final repo = ref.read(fleetRepositoryProvider);
  final result = await repo.getGroup(groupId);
  return result.when(success: (g) => g, failure: (_) => null);
});
