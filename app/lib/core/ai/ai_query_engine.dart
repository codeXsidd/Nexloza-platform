import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/alarms/data/alarm_repository.dart';
import '../../features/alarms/domain/entities/alarm_entity.dart';
import '../../features/devices/data/device_repository.dart';
import '../../features/devices/domain/entities/device_entity.dart';
import '../../features/devices/data/telemetry_repository.dart';
import '../../features/rule_engine/data/rule_repository.dart';
import '../../features/virtual_devices/data/digital_twin_repository.dart';
import '../../shared/models/result.dart';
import '../../core/errors/failures.dart';

enum AiQueryOperation {
  deviceCount,
  deviceList,
  onlineDeviceCount,
  offlineDeviceCount,
  deviceStatus,
  telemetryLatest,
  telemetryHistory,
  telemetryAggregate,
  telemetryMinMax,
  telemetryAverage,
  telemetrySum,
  alarmCount,
  alarmList,
  alarmHistory,
  ruleExecutionSummary,
  ruleList,
  digitalTwinStatus,
  sensorFreshness,
  projectSummary,
}

class AiQueryPlan {
  final AiQueryOperation operation;
  final String projectId;
  final String? deviceId;
  final String? sensorKey;
  final DateTime? fromTime;
  final DateTime? toTime;
  final String? aggregation;
  final int limit;
  final Map<String, dynamic>? filters;

  const AiQueryPlan({
    required this.operation,
    required this.projectId,
    this.deviceId,
    this.sensorKey,
    this.fromTime,
    this.toTime,
    this.aggregation,
    this.limit = 50,
    this.filters,
  });

  static AiQueryPlan? parsePlanFromAi(Map<String, dynamic> json) {
    final opStr = json['operation'] as String?;
    if (opStr == null) return null;

    final operation = AiQueryOperation.values.where((e) => e.name == opStr);
    if (operation.isEmpty) return null;

    var limit = (json['limit'] as int?) ?? 50;
    if (limit > 500) limit = 500;
    if (limit < 1) limit = 1;

    DateTime? fromTime;
    if (json['from_time'] != null) {
      fromTime = DateTime.tryParse(json['from_time'] as String);
    }
    DateTime? toTime;
    if (json['to_time'] != null) {
      toTime = DateTime.tryParse(json['to_time'] as String);
    }

    if (fromTime != null && toTime != null) {
      final range = toTime.difference(fromTime);
      if (range.inDays > 30) {
        toTime = fromTime.add(const Duration(days: 30));
      }
    }

    return AiQueryPlan(
      operation: operation.first,
      projectId: json['project_id'] as String? ?? '',
      deviceId: json['device_id'] as String?,
      sensorKey: json['sensor_key'] as String?,
      fromTime: fromTime,
      toTime: toTime,
      aggregation: json['aggregation'] as String?,
      limit: limit,
      filters: json['filters'] as Map<String, dynamic>?,
    );
  }
}

class AiQueryResult {
  final AiQueryOperation operation;
  final dynamic data;
  final int recordCount;
  final String? timeRange;
  final String? unit;
  final String? deviceScope;
  final bool partial;
  final String? message;

  const AiQueryResult({
    required this.operation,
    required this.data,
    required this.recordCount,
    this.timeRange,
    this.unit,
    this.deviceScope,
    this.partial = false,
    this.message,
  });

  Map<String, dynamic> toJson() => {
    'operation': operation.name,
    'data': data,
    'record_count': recordCount,
    'time_range': timeRange,
    'unit': unit,
    'device_scope': deviceScope,
    'partial': partial,
    'message': message,
  };
}

class AiQueryEngine {
  final DeviceRepository _deviceRepo;
  final TelemetryRepository _telemetryRepo;
  final AlarmRepository _alarmRepo;
  final RuleRepository _ruleRepo;
  final DigitalTwinRepository _twinRepo;

  AiQueryEngine(
    this._deviceRepo,
    this._telemetryRepo,
    this._alarmRepo,
    this._ruleRepo,
    this._twinRepo,
  );

  Future<Result<AiQueryResult>> executeQuery(AiQueryPlan plan) async {
    if (plan.projectId.isEmpty) {
      return Result.failure(
        const ValidationFailure('Project ID is required for queries'),
      );
    }

    try {
      return await switch (plan.operation) {
        AiQueryOperation.deviceCount => _queryDeviceCount(plan),
        AiQueryOperation.deviceList => _queryDeviceList(plan),
        AiQueryOperation.onlineDeviceCount => _queryOnlineDeviceCount(plan),
        AiQueryOperation.offlineDeviceCount => _queryOfflineDeviceCount(plan),
        AiQueryOperation.deviceStatus => _queryDeviceStatus(plan),
        AiQueryOperation.telemetryLatest => _queryTelemetryLatest(plan),
        AiQueryOperation.telemetryHistory => _queryTelemetryHistory(plan),
        AiQueryOperation.telemetryAggregate ||
        AiQueryOperation.telemetryAverage ||
        AiQueryOperation.telemetryMinMax ||
        AiQueryOperation.telemetrySum => _queryTelemetryAggregate(plan),
        AiQueryOperation.alarmCount => _queryAlarmCount(plan),
        AiQueryOperation.alarmList => _queryAlarmList(plan),
        AiQueryOperation.alarmHistory => _queryAlarmHistory(plan),
        AiQueryOperation.ruleExecutionSummary => _queryRuleExecutionSummary(
          plan,
        ),
        AiQueryOperation.ruleList => _queryRuleList(plan),
        AiQueryOperation.digitalTwinStatus => _queryDigitalTwinStatus(plan),
        AiQueryOperation.sensorFreshness => _querySensorFreshness(plan),
        AiQueryOperation.projectSummary => _queryProjectSummary(plan),
      };
    } catch (e) {
      return Result.failure(ServerFailure('Query failed: $e'));
    }
  }

  Future<Result<AiQueryResult>> _queryDeviceCount(AiQueryPlan plan) async {
    final result = await _deviceRepo.getDevices(
      projectId: plan.projectId,
      pageSize: 1000,
    );
    return result.when(
      success: (devices) => Result.success(
        AiQueryResult(
          operation: plan.operation,
          data: {'total': devices.length},
          recordCount: devices.length,
          deviceScope: 'project:${plan.projectId}',
        ),
      ),
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryDeviceList(AiQueryPlan plan) async {
    final result = await _deviceRepo.getDevices(
      projectId: plan.projectId,
      pageSize: plan.limit,
    );
    return result.when(
      success: (devices) => Result.success(
        AiQueryResult(
          operation: plan.operation,
          data: devices
              .map(
                (d) => {
                  'id': d.id,
                  'name': d.name,
                  'type': d.deviceType,
                  'is_online': d.isOnline,
                  'last_seen_at': d.lastSeenAt?.toIso8601String(),
                  'is_virtual': d.isVirtual,
                },
              )
              .toList(),
          recordCount: devices.length,
          partial: devices.length >= plan.limit,
          deviceScope: 'project:${plan.projectId}',
        ),
      ),
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryOnlineDeviceCount(
    AiQueryPlan plan,
  ) async {
    final result = await _deviceRepo.getDevices(
      projectId: plan.projectId,
      pageSize: 1000,
    );
    return result.when(
      success: (devices) {
        final online = devices.where((d) => d.isOnline).length;
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: {'online': online, 'total': devices.length},
            recordCount: online,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryOfflineDeviceCount(
    AiQueryPlan plan,
  ) async {
    final result = await _deviceRepo.getDevices(
      projectId: plan.projectId,
      pageSize: 1000,
    );
    return result.when(
      success: (devices) {
        final offline = devices.where((d) => !d.isOnline).length;
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: {'offline': offline, 'total': devices.length},
            recordCount: offline,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryDeviceStatus(AiQueryPlan plan) async {
    if (plan.deviceId == null) {
      return Result.failure(
        const ValidationFailure('Device ID required for device status'),
      );
    }
    final result = await _deviceRepo.getDevice(plan.deviceId!);
    return result.when(
      success: (device) => Result.success(
        AiQueryResult(
          operation: plan.operation,
          data: {
            'id': device.id,
            'name': device.name,
            'type': device.deviceType,
            'platform': device.hardwarePlatform.displayName,
            'is_online': device.isOnline,
            'last_seen_at': device.lastSeenAt?.toIso8601String(),
            'firmware': device.firmwareVersion,
            'is_virtual': device.isVirtual,
          },
          recordCount: 1,
          deviceScope: 'device:${plan.deviceId}',
        ),
      ),
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryTelemetryLatest(AiQueryPlan plan) async {
    if (plan.deviceId == null) {
      return Result.failure(
        const ValidationFailure('Device ID required for telemetry'),
      );
    }
    final result = await _telemetryRepo.getLatestPerSensor(
      deviceId: plan.deviceId!,
    );
    return result.when(
      success: (readings) {
        final data = readings.entries
            .map(
              (e) => {
                'sensor_key': e.key,
                'value': e.value.displayValue,
                'value_numeric': e.value.valueNumeric,
                'recorded_at': e.value.recordedAt.toIso8601String(),
              },
            )
            .toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            deviceScope: 'device:${plan.deviceId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryTelemetryHistory(AiQueryPlan plan) async {
    if (plan.deviceId == null || plan.sensorKey == null) {
      return Result.failure(
        const ValidationFailure(
          'Device ID and sensor key required for telemetry history',
        ),
      );
    }
    final result = await _telemetryRepo.getSensorReadings(
      deviceId: plan.deviceId!,
      sensorKey: plan.sensorKey!,
      from: plan.fromTime,
      to: plan.toTime,
      limit: plan.limit,
    );
    return result.when(
      success: (readings) {
        final data = readings
            .map(
              (r) => {
                'value': r.valueNumeric ?? r.displayValue,
                'recorded_at': r.recordedAt.toIso8601String(),
              },
            )
            .toList();
        String? timeRange;
        if (readings.length >= 2) {
          timeRange =
              '${readings.last.recordedAt.toIso8601String()}'
              ' to ${readings.first.recordedAt.toIso8601String()}';
        }
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: readings.length,
            timeRange: timeRange,
            deviceScope: 'device:${plan.deviceId}',
            partial: readings.length >= plan.limit,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryTelemetryAggregate(
    AiQueryPlan plan,
  ) async {
    if (plan.deviceId == null || plan.sensorKey == null) {
      return Result.failure(
        const ValidationFailure(
          'Device ID and sensor key required for aggregation',
        ),
      );
    }
    final result = await _telemetryRepo.getSensorReadings(
      deviceId: plan.deviceId!,
      sensorKey: plan.sensorKey!,
      from: plan.fromTime,
      to: plan.toTime,
      limit: 500,
    );
    return result.when(
      success: (readings) {
        final numeric = readings
            .where((r) => r.valueNumeric != null)
            .map((r) => r.valueNumeric!)
            .toList();
        if (numeric.isEmpty) {
          return Result.success(
            AiQueryResult(
              operation: plan.operation,
              data: {'message': 'No numeric data available'},
              recordCount: 0,
              deviceScope: 'device:${plan.deviceId}',
            ),
          );
        }

        final sum = numeric.fold(0.0, (a, b) => a + b);
        final avg = sum / numeric.length;
        final min = numeric.reduce((a, b) => a < b ? a : b);
        final max = numeric.reduce((a, b) => a > b ? a : b);

        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: {
              'count': numeric.length,
              'sum': double.parse(sum.toStringAsFixed(2)),
              'average': double.parse(avg.toStringAsFixed(2)),
              'min': double.parse(min.toStringAsFixed(2)),
              'max': double.parse(max.toStringAsFixed(2)),
              'sensor_key': plan.sensorKey,
            },
            recordCount: numeric.length,
            deviceScope: 'device:${plan.deviceId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryAlarmCount(AiQueryPlan plan) async {
    final result = await _alarmRepo.getAlarmStats(plan.projectId);
    return result.when(
      success: (stats) => Result.success(
        AiQueryResult(
          operation: plan.operation,
          data: {
            'total_active': stats.totalActive,
            'critical': stats.criticalCount,
            'high': stats.highCount,
            'medium': stats.mediumCount,
            'warning': stats.warningCount,
            'informational': stats.informationalCount,
            'acknowledged': stats.acknowledgedCount,
            'unacknowledged': stats.unacknowledgedCount,
          },
          recordCount: stats.totalActive,
          deviceScope: 'project:${plan.projectId}',
        ),
      ),
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryAlarmList(AiQueryPlan plan) async {
    final result = await _alarmRepo.getActiveAlarms(plan.projectId);
    return result.when(
      success: (alarms) {
        final data = alarms
            .take(plan.limit)
            .map(
              (a) => {
                'id': a.id,
                'title': a.title,
                'severity': a.severity.name,
                'status': a.status.name,
                'device_id': a.deviceId,
                'category': a.category,
                'first_occurred_at': a.firstOccurredAt.toIso8601String(),
                'occurrence_count': a.occurrenceCount,
              },
            )
            .toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            partial: alarms.length > plan.limit,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryAlarmHistory(AiQueryPlan plan) async {
    final result = await _alarmRepo.getAlarmHistory(
      plan.projectId,
      limit: plan.limit,
    );
    return result.when(
      success: (alarms) {
        final data = alarms
            .map(
              (a) => {
                'id': a.id,
                'title': a.title,
                'severity': a.severity.name,
                'status': a.status.name,
                'created_at': a.createdAt.toIso8601String(),
                'cleared_at': a.clearedAt?.toIso8601String(),
              },
            )
            .toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryRuleExecutionSummary(
    AiQueryPlan plan,
  ) async {
    final result = await _ruleRepo.getRules(projectId: plan.projectId);
    return result.when(
      success: (rules) {
        final data = rules
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'status': r.status.name,
                'is_enabled': r.isEnabled,
                'published_at': r.publishedAt?.toIso8601String(),
              },
            )
            .toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryRuleList(AiQueryPlan plan) async {
    final result = await _ruleRepo.getRules(projectId: plan.projectId);
    return result.when(
      success: (rules) {
        final data = rules
            .take(plan.limit)
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'description': r.description,
                'status': r.status.name,
              },
            )
            .toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            deviceScope: 'project:${plan.projectId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryDigitalTwinStatus(
    AiQueryPlan plan,
  ) async {
    if (plan.deviceId == null) {
      return Result.failure(
        const ValidationFailure('Device ID required for twin status'),
      );
    }
    final result = await _twinRepo.getState(plan.deviceId!);
    return result.when(
      success: (twin) {
        final mismatches = twin.getMismatches();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: {
              'device_id': twin.deviceId,
              'sync_status': twin.syncStatus.name,
              'reported_version': twin.reportedVersion,
              'desired_version': twin.desiredVersion,
              'reported_state': twin.reportedState,
              'desired_state': twin.desiredState,
              'mismatches': mismatches,
              'mismatch_count': mismatches.length,
              'last_sync_at': twin.lastSyncAt?.toIso8601String(),
              'reported_at': twin.reportedAt?.toIso8601String(),
              'desired_at': twin.desiredAt?.toIso8601String(),
            },
            recordCount: 1,
            deviceScope: 'device:${plan.deviceId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _querySensorFreshness(AiQueryPlan plan) async {
    if (plan.deviceId == null) {
      return Result.failure(
        const ValidationFailure('Device ID required for sensor freshness'),
      );
    }
    final result = await _telemetryRepo.getLatestPerSensor(
      deviceId: plan.deviceId!,
    );
    return result.when(
      success: (readings) {
        final now = DateTime.now();
        final data = readings.entries.map((e) {
          final age = now.difference(e.value.recordedAt);
          return {
            'sensor_key': e.key,
            'last_reading_at': e.value.recordedAt.toIso8601String(),
            'age_minutes': age.inMinutes,
            'is_stale': age.inMinutes > 30,
            'last_value': e.value.displayValue,
          };
        }).toList();
        return Result.success(
          AiQueryResult(
            operation: plan.operation,
            data: data,
            recordCount: data.length,
            deviceScope: 'device:${plan.deviceId}',
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AiQueryResult>> _queryProjectSummary(AiQueryPlan plan) async {
    final devicesResult = await _deviceRepo.getDevices(
      projectId: plan.projectId,
      pageSize: 1000,
    );
    final alarmsResult = await _alarmRepo.getAlarmStats(plan.projectId);

    final devices = devicesResult.when(
      success: (d) => d,
      failure: (_) => <Device>[],
    );
    final alarmStats = alarmsResult.when(
      success: (s) => s,
      failure: (_) => AlarmStats.empty(),
    );

    final online = devices.where((d) => d.isOnline).length;
    final total = devices.length;

    return Result.success(
      AiQueryResult(
        operation: plan.operation,
        data: {
          'devices': {
            'total': total,
            'online': online,
            'offline': total - online,
          },
          'alarms': {
            'total_active': alarmStats.totalActive,
            'critical': alarmStats.criticalCount,
            'high': alarmStats.highCount,
            'unacknowledged': alarmStats.unacknowledgedCount,
          },
        },
        recordCount: 1,
        deviceScope: 'project:${plan.projectId}',
      ),
    );
  }
}

final aiQueryEngineProvider = Provider<AiQueryEngine>((ref) {
  return AiQueryEngine(
    ref.watch(deviceRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(alarmRepositoryProvider),
    ref.watch(ruleRepositoryProvider),
    ref.watch(digitalTwinRepositoryProvider),
  );
});
