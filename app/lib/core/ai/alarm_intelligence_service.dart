import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/alarms/data/alarm_repository.dart';
import '../../features/alarms/domain/entities/alarm_entity.dart';
import '../../features/devices/data/device_repository.dart';
import '../../features/devices/data/telemetry_repository.dart';
import '../../features/devices/domain/entities/telemetry_entity.dart';
import '../../shared/models/result.dart';

class AlarmExplanationContext {
  final Alarm alarm;
  final List<TelemetryReading> relatedTelemetry;
  final String? deviceName;
  final List<Alarm> recentAlarmHistory;
  final String? occurrencePattern;
  final String? escalationInfo;

  const AlarmExplanationContext({
    required this.alarm,
    required this.relatedTelemetry,
    this.deviceName,
    required this.recentAlarmHistory,
    this.occurrencePattern,
    this.escalationInfo,
  });

  Map<String, dynamic> toContextMap() => {
    'alarm': {
      'id': alarm.id,
      'title': alarm.title,
      'message': alarm.message,
      'severity': alarm.severity.name,
      'status': alarm.status.name,
      'category': alarm.category,
      'condition_value': alarm.conditionValue,
      'threshold_value': alarm.thresholdValue,
      'occurrence_count': alarm.occurrenceCount,
      'first_occurred_at': alarm.firstOccurredAt.toIso8601String(),
      'last_occurred_at': alarm.lastOccurredAt.toIso8601String(),
      'duration_minutes': alarm.duration.inMinutes,
    },
    'device_name': deviceName,
    'related_telemetry': relatedTelemetry
        .take(20)
        .map(
          (r) => {
            'sensor_key': r.sensorKey,
            'value': r.displayValue,
            'recorded_at': r.recordedAt.toIso8601String(),
          },
        )
        .toList(),
    'recent_history': recentAlarmHistory
        .take(5)
        .map(
          (a) => {
            'severity': a.severity.name,
            'status': a.status.name,
            'occurred_at': a.lastOccurredAt.toIso8601String(),
          },
        )
        .toList(),
    'occurrence_pattern': occurrencePattern,
    'escalation_info': escalationInfo,
  };
}

class AlarmPatternSummary {
  final String projectId;
  final int totalActiveAlarms;
  final Map<String, int> bySeverity;
  final List<Map<String, dynamic>> topDevices;
  final List<Map<String, dynamic>> recurringAlarms;
  final Duration? averageResolutionTime;
  final int unacknowledgedCount;

  const AlarmPatternSummary({
    required this.projectId,
    required this.totalActiveAlarms,
    required this.bySeverity,
    required this.topDevices,
    required this.recurringAlarms,
    this.averageResolutionTime,
    required this.unacknowledgedCount,
  });
}

class IncidentSummary {
  final String projectId;
  final String timeRange;
  final int alarmsRaised;
  final int alarmsCleared;
  final int escalations;
  final List<Map<String, dynamic>> topCategories;
  final List<Map<String, dynamic>> criticalEvents;

  const IncidentSummary({
    required this.projectId,
    required this.timeRange,
    required this.alarmsRaised,
    required this.alarmsCleared,
    required this.escalations,
    required this.topCategories,
    required this.criticalEvents,
  });
}

class AlarmIntelligenceService {
  final AlarmRepository _alarmRepo;
  final TelemetryRepository _telemetryRepo;
  final DeviceRepository _deviceRepo;

  AlarmIntelligenceService(
    this._alarmRepo,
    this._telemetryRepo,
    this._deviceRepo,
  );

  Future<Result<AlarmExplanationContext>> buildAlarmExplanation({
    required String alarmId,
  }) async {
    final alarmResult = await _alarmRepo.getAlarmById(alarmId);
    return alarmResult.when(
      success: (alarm) async {
        List<TelemetryReading> telemetry = [];
        String? deviceName;

        if (alarm.deviceId != null) {
          final telResult = await _telemetryRepo.getLatestReadings(
            deviceId: alarm.deviceId!,
            limit: 50,
          );
          telResult.when(
            success: (readings) => telemetry = readings,
            failure: (_) {},
          );

          final devResult = await _deviceRepo.getDevice(alarm.deviceId!);
          devResult.when(
            success: (device) => deviceName = device.name,
            failure: (_) {},
          );
        }

        final historyResult = await _alarmRepo.getAlarmHistory(
          alarm.projectId,
          limit: 10,
        );
        final history = historyResult.when(
          success: (alarms) =>
              alarms.where((a) => a.alarmKey == alarm.alarmKey).toList(),
          failure: (_) => <Alarm>[],
        );

        String? occurrencePattern;
        if (alarm.occurrenceCount > 1) {
          final duration = alarm.lastOccurredAt.difference(
            alarm.firstOccurredAt,
          );
          occurrencePattern =
              'Recurring: ${alarm.occurrenceCount} times over ${duration.inHours > 0 ? "${duration.inHours}h" : "${duration.inMinutes}min"}';
        } else {
          occurrencePattern = 'First occurrence';
        }

        String? escalationInfo;
        if (alarm.isEscalated) {
          escalationInfo =
              'Escalated to stage ${alarm.escalationStage} at ${alarm.escalatedAt?.toIso8601String()}';
        }

        return Result.success(
          AlarmExplanationContext(
            alarm: alarm,
            relatedTelemetry: telemetry,
            deviceName: deviceName,
            recentAlarmHistory: history,
            occurrencePattern: occurrencePattern,
            escalationInfo: escalationInfo,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<AlarmPatternSummary>> buildPatternSummary({
    required String projectId,
  }) async {
    final result = await _alarmRepo.getActiveAlarms(projectId);
    return result.when(
      success: (alarms) {
        final bySeverity = <String, int>{};
        final byDevice = <String, int>{};
        final byKey = <String, Alarm>{};

        for (final a in alarms) {
          bySeverity[a.severity.name] = (bySeverity[a.severity.name] ?? 0) + 1;
          if (a.deviceId != null) {
            byDevice[a.deviceId!] = (byDevice[a.deviceId!] ?? 0) + 1;
          }
          byKey.putIfAbsent(a.alarmKey, () => a);
        }

        final topDevices = byDevice.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final recurring = alarms
            .where((a) => a.occurrenceCount > 1)
            .map(
              (a) => {
                'alarm_key': a.alarmKey,
                'title': a.title,
                'count': a.occurrenceCount,
                'last_occurred': a.lastOccurredAt.toIso8601String(),
              },
            )
            .toList();

        return Result.success(
          AlarmPatternSummary(
            projectId: projectId,
            totalActiveAlarms: alarms.length,
            bySeverity: bySeverity,
            topDevices: topDevices
                .take(5)
                .map((e) => {'device_id': e.key, 'count': e.value})
                .toList(),
            recurringAlarms: recurring,
            unacknowledgedCount: alarms.where((a) => a.isActive).length,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<IncidentSummary>> buildIncidentSummary({
    required String projectId,
    required DateTime from,
    required DateTime to,
  }) async {
    final result = await _alarmRepo.getAlarmHistory(projectId, limit: 200);
    return result.when(
      success: (alarms) {
        final inRange = alarms
            .where((a) => a.createdAt.isAfter(from) && a.createdAt.isBefore(to))
            .toList();

        final cleared = inRange.where((a) => a.isCleared).length;
        final escalated = inRange.where((a) => a.isEscalated).length;

        final byCategory = <String, int>{};
        for (final a in inRange) {
          byCategory[a.category] = (byCategory[a.category] ?? 0) + 1;
        }
        final topCats = byCategory.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final critical = inRange
            .where((a) => a.isCritical)
            .map(
              (a) => {
                'title': a.title,
                'timestamp': a.createdAt.toIso8601String(),
                'device_id': a.deviceId,
              },
            )
            .toList();

        return Result.success(
          IncidentSummary(
            projectId: projectId,
            timeRange: '${from.toIso8601String()} to ${to.toIso8601String()}',
            alarmsRaised: inRange.length,
            alarmsCleared: cleared,
            escalations: escalated,
            topCategories: topCats
                .take(5)
                .map((e) => {'category': e.key, 'count': e.value})
                .toList(),
            criticalEvents: critical,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }
}

final alarmIntelligenceServiceProvider = Provider<AlarmIntelligenceService>((
  ref,
) {
  return AlarmIntelligenceService(
    ref.watch(alarmRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(deviceRepositoryProvider),
  );
});
