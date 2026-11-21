import 'dart:math' as math;

import '../../../devices/domain/entities/device_entity.dart';

class DeviceGroup {
  final String id;
  final String projectId;
  final String name;
  final String? description;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Device> devices;
  final int deviceCount;

  const DeviceGroup({
    required this.id,
    required this.projectId,
    required this.name,
    this.description,
    this.metadata = const {},
    required this.createdAt,
    required this.updatedAt,
    this.devices = const [],
    this.deviceCount = 0,
  });

  factory DeviceGroup.fromJson(Map<String, dynamic> json) {
    final members = json['device_group_members'] as List?;
    final devices = members
            ?.map((m) {
              final d = m['devices'];
              return d != null ? Device.fromJson(d as Map<String, dynamic>) : null;
            })
            .whereType<Device>()
            .toList() ??
        [];

    return DeviceGroup(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      devices: devices,
      deviceCount: json['device_count'] as int? ?? devices.length,
    );
  }

  Map<String, dynamic> toJson() => {
        'project_id': projectId,
        'name': name,
        'description': description,
        'metadata': metadata,
      };

  int get onlineCount => devices.where((d) => d.isOnline).length;
  int get offlineCount => devices.where((d) => !d.isOnline).length;
  double get healthPercent =>
      devices.isEmpty ? 0 : (onlineCount / devices.length) * 100;

  DeviceGroup copyWith({
    String? name,
    String? description,
    Map<String, dynamic>? metadata,
    List<Device>? devices,
  }) {
    return DeviceGroup(
      id: id,
      projectId: projectId,
      name: name ?? this.name,
      description: description ?? this.description,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      devices: devices ?? this.devices,
      deviceCount: (devices ?? this.devices).length,
    );
  }
}

class DeviceLocation {
  final String deviceId;
  final String deviceName;
  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracy;
  final bool isOnline;
  final DateTime? lastUpdated;

  const DeviceLocation({
    required this.deviceId,
    required this.deviceName,
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.accuracy,
    this.isOnline = false,
    this.lastUpdated,
  });

  factory DeviceLocation.fromTelemetry(
    String deviceId,
    String deviceName,
    Map<String, dynamic> gpsData, {
    bool isOnline = false,
  }) {
    return DeviceLocation(
      deviceId: deviceId,
      deviceName: deviceName,
      latitude: (gpsData['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (gpsData['longitude'] as num?)?.toDouble() ?? 0,
      altitude: (gpsData['altitude'] as num?)?.toDouble(),
      accuracy: (gpsData['accuracy'] as num?)?.toDouble(),
      isOnline: isOnline,
      lastUpdated: gpsData['recorded_at'] != null
          ? DateTime.tryParse(gpsData['recorded_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'device_name': deviceName,
        'latitude': latitude,
        'longitude': longitude,
        if (altitude != null) 'altitude': altitude,
        if (accuracy != null) 'accuracy': accuracy,
        'is_online': isOnline,
        if (lastUpdated != null) 'last_updated': lastUpdated!.toIso8601String(),
      };
}

class GeofenceZone {
  final String id;
  final String projectId;
  final String name;
  final double centerLatitude;
  final double centerLongitude;
  final double radiusMeters;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GeofenceZone({
    required this.id,
    required this.projectId,
    required this.name,
    required this.centerLatitude,
    required this.centerLongitude,
    required this.radiusMeters,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GeofenceZone.fromJson(Map<String, dynamic> json) {
    return GeofenceZone(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      name: json['name'] as String,
      centerLatitude: (json['center_latitude'] as num).toDouble(),
      centerLongitude: (json['center_longitude'] as num).toDouble(),
      radiusMeters: (json['radius_meters'] as num).toDouble(),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'project_id': projectId,
        'name': name,
        'center_latitude': centerLatitude,
        'center_longitude': centerLongitude,
        'radius_meters': radiusMeters,
        'is_active': isActive,
      };

  bool containsPoint(double lat, double lng) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat - centerLatitude);
    final dLng = _toRadians(lng - centerLongitude);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(centerLatitude)) *
            math.cos(_toRadians(lat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c <= radiusMeters;
  }

  static double _toRadians(double deg) => deg * math.pi / 180;
}

enum FleetHealthStatus {
  healthy,
  degraded,
  critical;

  String get displayName => switch (this) {
        healthy => 'Healthy',
        degraded => 'Degraded',
        critical => 'Critical',
      };
}

class FleetHealthSummary {
  final int totalDevices;
  final int onlineDevices;
  final int offlineDevices;
  final int totalGroups;
  final Map<String, int> devicesByType;
  final Map<String, int> devicesByPlatform;
  final Map<String, int> devicesByFirmware;
  final FleetHealthStatus status;

  const FleetHealthSummary({
    required this.totalDevices,
    required this.onlineDevices,
    required this.offlineDevices,
    required this.totalGroups,
    this.devicesByType = const {},
    this.devicesByPlatform = const {},
    this.devicesByFirmware = const {},
    required this.status,
  });

  double get uptimePercent =>
      totalDevices == 0 ? 0 : (onlineDevices / totalDevices) * 100;

  factory FleetHealthSummary.fromDevices(
    List<Device> devices,
    int groupCount,
  ) {
    final online = devices.where((d) => d.isOnline).length;
    final offline = devices.length - online;
    final byType = <String, int>{};
    final byPlatform = <String, int>{};
    final byFirmware = <String, int>{};

    for (final d in devices) {
      byType[d.deviceType] = (byType[d.deviceType] ?? 0) + 1;
      byPlatform[d.hardwarePlatform.name] =
          (byPlatform[d.hardwarePlatform.name] ?? 0) + 1;
      final fw = d.firmwareVersion ?? 'unknown';
      byFirmware[fw] = (byFirmware[fw] ?? 0) + 1;
    }

    final percent = devices.isEmpty ? 100.0 : (online / devices.length) * 100;
    final status = percent >= 90
        ? FleetHealthStatus.healthy
        : percent >= 50
            ? FleetHealthStatus.degraded
            : FleetHealthStatus.critical;

    return FleetHealthSummary(
      totalDevices: devices.length,
      onlineDevices: online,
      offlineDevices: offline,
      totalGroups: groupCount,
      devicesByType: byType,
      devicesByPlatform: byPlatform,
      devicesByFirmware: byFirmware,
      status: status,
    );
  }
}
