import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../../devices/domain/entities/device_entity.dart';
import '../domain/entities/device_group_entity.dart';

class FleetRepository {
  final SupabaseClient _client;

  FleetRepository(this._client);

  // ── Device Groups ────────────────────────────────────────────

  Future<Result<List<DeviceGroup>>> getGroups({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('device_groups')
          .select('*, device_group_members(devices(*))')
          .eq('project_id', projectId)
          .order('name');
      final groups = (response as List)
          .map((e) => DeviceGroup.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(groups);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<DeviceGroup>> getGroup(String groupId) async {
    try {
      final response = await _client
          .from('device_groups')
          .select('*, device_group_members(devices(*))')
          .eq('id', groupId)
          .single();
      return Result.success(DeviceGroup.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<DeviceGroup>> createGroup({
    required String projectId,
    required String name,
    String? description,
  }) async {
    try {
      final response = await _client
          .from('device_groups')
          .insert({
            'project_id': projectId,
            'name': name,
            'description': description,
          })
          .select('*, device_group_members(devices(*))')
          .single();
      return Result.success(DeviceGroup.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> updateGroup({
    required String groupId,
    String? name,
    String? description,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      await _client.from('device_groups').update(updates).eq('id', groupId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deleteGroup(String groupId) async {
    try {
      await _client.from('device_groups').delete().eq('id', groupId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> addDeviceToGroup({
    required String groupId,
    required String deviceId,
  }) async {
    try {
      await _client.from('device_group_members').insert({
        'device_group_id': groupId,
        'device_id': deviceId,
      });
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> removeDeviceFromGroup({
    required String groupId,
    required String deviceId,
  }) async {
    try {
      await _client
          .from('device_group_members')
          .delete()
          .eq('device_group_id', groupId)
          .eq('device_id', deviceId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> addDevicesToGroup({
    required String groupId,
    required List<String> deviceIds,
  }) async {
    try {
      final rows = deviceIds
          .map((id) => {'device_group_id': groupId, 'device_id': id})
          .toList();
      await _client.from('device_group_members').upsert(rows);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  // ── Fleet Health ─────────────────────────────────────────────

  Future<Result<FleetHealthSummary>> getFleetHealth({
    required String projectId,
  }) async {
    try {
      final devicesRes = await _client
          .from('devices')
          .select()
          .eq('project_id', projectId)
          .eq('is_virtual', false);
      final devices = (devicesRes as List)
          .map((e) => Device.fromJson(e as Map<String, dynamic>))
          .toList();

      final groupsRes = await _client
          .from('device_groups')
          .select('id')
          .eq('project_id', projectId);
      final groupCount = (groupsRes as List).length;

      return Result.success(
        FleetHealthSummary.fromDevices(devices, groupCount),
      );
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  // ── Geolocation ──────────────────────────────────────────────

  Future<Result<List<DeviceLocation>>> getDeviceLocations({
    required String projectId,
  }) async {
    try {
      final devicesRes = await _client
          .from('devices')
          .select()
          .eq('project_id', projectId)
          .eq('is_virtual', false);
      final devices = (devicesRes as List)
          .map((e) => Device.fromJson(e as Map<String, dynamic>))
          .toList();

      final locations = <DeviceLocation>[];
      for (final device in devices) {
        final lat = device.metadata['latitude'];
        final lng = device.metadata['longitude'];
        if (lat != null && lng != null) {
          locations.add(
            DeviceLocation(
              deviceId: device.id,
              deviceName: device.name,
              latitude: (lat as num).toDouble(),
              longitude: (lng as num).toDouble(),
              isOnline: device.isOnline,
              lastUpdated: device.lastSeenAt,
            ),
          );
        }
      }

      return Result.success(locations);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  // ── Geofence Zones ───────────────────────────────────────────

  Future<Result<List<GeofenceZone>>> getGeofenceZones({
    required String projectId,
  }) async {
    try {
      final response = await _client
          .from('geofence_zones')
          .select()
          .eq('project_id', projectId)
          .order('name');
      final zones = (response as List)
          .map((e) => GeofenceZone.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(zones);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<GeofenceZone>> createGeofenceZone({
    required String projectId,
    required String name,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
  }) async {
    try {
      final response = await _client
          .from('geofence_zones')
          .insert({
            'project_id': projectId,
            'name': name,
            'center_latitude': centerLatitude,
            'center_longitude': centerLongitude,
            'radius_meters': radiusMeters,
          })
          .select()
          .single();
      return Result.success(GeofenceZone.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> deleteGeofenceZone(String zoneId) async {
    try {
      await _client.from('geofence_zones').delete().eq('id', zoneId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  // ── Data Export ──────────────────────────────────────────────

  Future<Result<List<Map<String, dynamic>>>> exportTelemetry({
    required String projectId,
    String? deviceId,
    DateTime? from,
    DateTime? to,
    int limit = 10000,
  }) async {
    try {
      var query = _client
          .from('telemetry')
          .select('*, devices!inner(project_id, name)');

      if (deviceId != null) {
        query = query.eq('device_id', deviceId);
      } else {
        query = query.eq('devices.project_id', projectId);
      }

      if (from != null) {
        query = query.gte('recorded_at', from.toIso8601String());
      }
      if (to != null) {
        query = query.lte('recorded_at', to.toIso8601String());
      }

      final response = await query
          .order('recorded_at', ascending: false)
          .limit(limit);

      return Result.success((response as List).cast<Map<String, dynamic>>());
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final fleetRepositoryProvider = Provider<FleetRepository>((ref) {
  return FleetRepository(ref.watch(supabaseClientProvider));
});
