import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/devices/data/device_repository.dart';
import '../../features/devices/data/telemetry_repository.dart';
import '../../features/alarms/data/alarm_repository.dart';
import '../../features/virtual_devices/data/digital_twin_repository.dart';
import '../../features/rule_engine/data/rule_repository.dart';
import 'ai_gateway_service.dart';

class AiContextPayload {
  final String summary;
  final List<Map<String, dynamic>>? devices;
  final List<Map<String, dynamic>>? telemetry;
  final List<Map<String, dynamic>>? alarms;
  final Map<String, dynamic>? twinState;
  final List<Map<String, dynamic>>? rules;
  final Map<String, dynamic>? metadata;

  const AiContextPayload({
    required this.summary,
    this.devices,
    this.telemetry,
    this.alarms,
    this.twinState,
    this.rules,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
    'summary': summary,
    if (devices != null) 'devices': devices,
    if (telemetry != null) 'telemetry': telemetry,
    if (alarms != null) 'alarms': alarms,
    if (twinState != null) 'twin_state': twinState,
    if (rules != null) 'rules': rules,
    if (metadata != null) 'metadata': metadata,
  };
}

class AiContextService {
  final DeviceRepository _deviceRepo;
  final TelemetryRepository _telemetryRepo;
  final AlarmRepository _alarmRepo;
  final DigitalTwinRepository _twinRepo;
  final RuleRepository _ruleRepo;

  AiContextService(
    this._deviceRepo,
    this._telemetryRepo,
    this._alarmRepo,
    this._twinRepo,
    this._ruleRepo,
  );

  Future<AiContextPayload> buildContext({
    required String projectId,
    String? deviceId,
    required AiContextType contextType,
    int maxDevices = 10,
    int maxTelemetryPerDevice = 20,
    int maxAlarms = 10,
  }) async {
    return switch (contextType) {
      AiContextType.device => _buildDeviceContext(
        projectId,
        deviceId!,
        maxTelemetryPerDevice,
        maxAlarms,
      ),
      AiContextType.alarm => _buildAlarmContext(projectId, maxAlarms),
      AiContextType.telemetry => _buildTelemetryContext(
        projectId,
        maxDevices,
        maxTelemetryPerDevice,
      ),
      AiContextType.automation => _buildAutomationContext(projectId),
      AiContextType.digitalTwin => _buildDigitalTwinContext(
        projectId,
        deviceId!,
      ),
      AiContextType.general => _buildGeneralContext(
        projectId,
        maxDevices,
        maxAlarms,
      ),
    };
  }

  Future<AiContextPayload> _buildDeviceContext(
    String projectId,
    String deviceId,
    int maxTelemetry,
    int maxAlarms,
  ) async {
    final deviceResult = await _deviceRepo.getDevice(deviceId);
    Map<String, dynamic>? deviceJson;
    deviceResult.when(
      success: (d) => deviceJson = d.toJson()..['id'] = d.id,
      failure: (_) {},
    );

    final telemetryResult = await _telemetryRepo.getLatestReadings(
      deviceId: deviceId,
      limit: maxTelemetry,
    );
    List<Map<String, dynamic>>? telemetryData;
    telemetryResult.when(
      success: (readings) {
        telemetryData = readings
            .map(
              (r) => {
                'sensor_key': r.sensorKey,
                'value': r.displayValue,
                'recorded_at': r.recordedAt.toIso8601String(),
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    final alarmsResult = await _alarmRepo.getActiveAlarms(projectId);
    List<Map<String, dynamic>>? alarmData;
    alarmsResult.when(
      success: (alarmList) {
        final deviceAlarms = alarmList
            .where((a) => a.deviceId == deviceId)
            .take(maxAlarms);
        alarmData = deviceAlarms
            .map(
              (a) => {
                'id': a.id,
                'severity': a.severity.name,
                'status': a.status.name,
                'title': a.title,
                'message': a.message,
                'last_occurred_at': a.lastOccurredAt.toIso8601String(),
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    Map<String, dynamic>? twinData;
    final twinResult = await _twinRepo.getState(deviceId);
    twinResult.when(
      success: (twin) {
        twinData = {
          'reported_state': twin.reportedState,
          'desired_state': twin.desiredState,
          'sync_status': twin.syncStatus.name,
          'mismatches': twin.getMismatches(),
          'reported_at': twin.reportedAt?.toIso8601String(),
          'desired_at': twin.desiredAt?.toIso8601String(),
        };
      },
      failure: (_) {},
    );

    final deviceName = deviceJson?['name'] ?? deviceId;
    return AiContextPayload(
      summary: 'Device context for "$deviceName" in project $projectId',
      devices: deviceJson != null ? [deviceJson!] : null,
      telemetry: telemetryData,
      alarms: alarmData,
      twinState: twinData,
    );
  }

  Future<AiContextPayload> _buildAlarmContext(
    String projectId,
    int maxAlarms,
  ) async {
    final alarmsResult = await _alarmRepo.getActiveAlarms(projectId);
    List<Map<String, dynamic>>? alarmData;
    alarmsResult.when(
      success: (alarmList) {
        alarmData = alarmList
            .take(maxAlarms)
            .map(
              (a) => {
                'id': a.id,
                'severity': a.severity.name,
                'status': a.status.name,
                'title': a.title,
                'message': a.message,
                'device_id': a.deviceId,
                'category': a.category,
                'occurrence_count': a.occurrenceCount,
                'first_occurred_at': a.firstOccurredAt.toIso8601String(),
                'last_occurred_at': a.lastOccurredAt.toIso8601String(),
                'condition_value': a.conditionValue,
                'threshold_value': a.thresholdValue,
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    return AiContextPayload(
      summary: 'Alarm context for project $projectId',
      alarms: alarmData,
      metadata: {'total_alarms': alarmData?.length ?? 0},
    );
  }

  Future<AiContextPayload> _buildTelemetryContext(
    String projectId,
    int maxDevices,
    int maxTelemetryPerDevice,
  ) async {
    final devicesResult = await _deviceRepo.getDevices(
      projectId: projectId,
      pageSize: maxDevices,
    );
    List<Map<String, dynamic>>? deviceData;
    List<Map<String, dynamic>>? telemetryData;

    await devicesResult.when(
      success: (devices) async {
        deviceData = devices
            .map(
              (d) => {
                'id': d.id,
                'name': d.name,
                'device_type': d.deviceType,
                'is_online': d.isOnline,
                'last_seen_at': d.lastSeenAt?.toIso8601String(),
                'is_virtual': d.isVirtual,
              },
            )
            .toList();

        telemetryData = [];
        for (final device in devices.take(5)) {
          final result = await _telemetryRepo.getLatestReadings(
            deviceId: device.id,
            limit: maxTelemetryPerDevice,
          );
          result.when(
            success: (readings) {
              for (final r in readings) {
                telemetryData!.add({
                  'device_id': device.id,
                  'device_name': device.name,
                  'sensor_key': r.sensorKey,
                  'value': r.displayValue,
                  'recorded_at': r.recordedAt.toIso8601String(),
                });
              }
            },
            failure: (_) {},
          );
        }
      },
      failure: (_) async {},
    );

    return AiContextPayload(
      summary: 'Telemetry context for project $projectId',
      devices: deviceData,
      telemetry: telemetryData,
    );
  }

  Future<AiContextPayload> _buildAutomationContext(String projectId) async {
    final rulesResult = await _ruleRepo.getRules(projectId: projectId);
    List<Map<String, dynamic>>? ruleData;
    rulesResult.when(
      success: (rules) {
        ruleData = rules
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'description': r.description,
                'status': r.status.name,
                'trigger_count': r.ruleGraph?.triggerNodes.length ?? 0,
                'node_count': r.ruleGraph?.nodes.length ?? 0,
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    return AiContextPayload(
      summary: 'Automation context for project $projectId',
      rules: ruleData,
    );
  }

  Future<AiContextPayload> _buildDigitalTwinContext(
    String projectId,
    String deviceId,
  ) async {
    Map<String, dynamic>? twinData;
    final twinResult = await _twinRepo.getState(deviceId);
    twinResult.when(
      success: (twin) {
        twinData = {
          'device_id': twin.deviceId,
          'reported_state': twin.reportedState,
          'desired_state': twin.desiredState,
          'sync_status': twin.syncStatus.name,
          'reported_version': twin.reportedVersion,
          'desired_version': twin.desiredVersion,
          'mismatches': twin.getMismatches(),
          'reported_at': twin.reportedAt?.toIso8601String(),
          'desired_at': twin.desiredAt?.toIso8601String(),
          'last_sync_at': twin.lastSyncAt?.toIso8601String(),
        };
      },
      failure: (_) {},
    );

    final telemetryResult = await _telemetryRepo.getLatestReadings(
      deviceId: deviceId,
      limit: 20,
    );
    List<Map<String, dynamic>>? telemetryData;
    telemetryResult.when(
      success: (readings) {
        telemetryData = readings
            .map(
              (r) => {
                'sensor_key': r.sensorKey,
                'value': r.displayValue,
                'recorded_at': r.recordedAt.toIso8601String(),
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    return AiContextPayload(
      summary: 'Digital Twin context for device $deviceId',
      twinState: twinData,
      telemetry: telemetryData,
    );
  }

  Future<AiContextPayload> _buildGeneralContext(
    String projectId,
    int maxDevices,
    int maxAlarms,
  ) async {
    final devicesResult = await _deviceRepo.getDevices(
      projectId: projectId,
      pageSize: maxDevices,
    );
    List<Map<String, dynamic>>? deviceData;
    int onlineCount = 0;
    int totalCount = 0;

    devicesResult.when(
      success: (devices) {
        totalCount = devices.length;
        onlineCount = devices.where((d) => d.isOnline).length;
        deviceData = devices
            .map(
              (d) => {
                'id': d.id,
                'name': d.name,
                'device_type': d.deviceType,
                'is_online': d.isOnline,
                'is_virtual': d.isVirtual,
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    final alarmsResult = await _alarmRepo.getActiveAlarms(projectId);
    List<Map<String, dynamic>>? alarmData;
    alarmsResult.when(
      success: (alarmList) {
        alarmData = alarmList
            .take(maxAlarms)
            .map(
              (a) => {
                'id': a.id,
                'severity': a.severity.name,
                'status': a.status.name,
                'title': a.title,
                'device_id': a.deviceId,
              },
            )
            .toList();
      },
      failure: (_) {},
    );

    return AiContextPayload(
      summary: 'Project overview for $projectId',
      devices: deviceData,
      alarms: alarmData,
      metadata: {
        'total_devices': totalCount,
        'online_devices': onlineCount,
        'offline_devices': totalCount - onlineCount,
        'active_alarms': alarmData?.length ?? 0,
      },
    );
  }
}

final aiContextServiceProvider = Provider<AiContextService>((ref) {
  return AiContextService(
    ref.watch(deviceRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(alarmRepositoryProvider),
    ref.watch(digitalTwinRepositoryProvider),
    ref.watch(ruleRepositoryProvider),
  );
});
