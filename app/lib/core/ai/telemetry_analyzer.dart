import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/alarms/domain/entities/alarm_entity.dart';
import '../../features/devices/domain/entities/device_command_entity.dart';
import '../../features/devices/domain/entities/device_entity.dart';
import '../../features/devices/domain/entities/telemetry_entity.dart';
import '../../features/virtual_devices/domain/entities/digital_twin_state.dart';

enum TrendDirection { rising, falling, stable, insufficientData }

class TrendAnalysis {
  final TrendDirection direction;
  final double slope;
  final double rSquared;
  final double startValue;
  final double endValue;
  final double changePercent;
  final String period;
  final String sensorKey;
  final String? unit;

  const TrendAnalysis({
    required this.direction,
    required this.slope,
    required this.rSquared,
    required this.startValue,
    required this.endValue,
    required this.changePercent,
    required this.period,
    required this.sensorKey,
    this.unit,
  });

  Map<String, dynamic> toJson() => {
    'direction': direction.name,
    'slope': double.parse(slope.toStringAsFixed(4)),
    'r_squared': double.parse(rSquared.toStringAsFixed(4)),
    'start_value': double.parse(startValue.toStringAsFixed(2)),
    'end_value': double.parse(endValue.toStringAsFixed(2)),
    'change_percent': double.parse(changePercent.toStringAsFixed(2)),
    'period': period,
    'sensor_key': sensorKey,
    'unit': unit,
  };
}

enum AnomalyType { spike, drop, outOfRange, stale, highVariance, suddenChange }

class AnomalyResult {
  final AnomalyType type;
  final double value;
  final double expectedMin;
  final double expectedMax;
  final DateTime timestamp;
  final String sensorKey;
  final String severity;
  final String description;

  const AnomalyResult({
    required this.type,
    required this.value,
    required this.expectedMin,
    required this.expectedMax,
    required this.timestamp,
    required this.sensorKey,
    required this.severity,
    required this.description,
  });

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'value': value,
    'expected_range': [expectedMin, expectedMax],
    'timestamp': timestamp.toIso8601String(),
    'sensor_key': sensorKey,
    'severity': severity,
    'description': description,
  };
}

class DeviceHealthMetrics {
  final String deviceId;
  final String deviceName;
  final double connectionUptime;
  final Duration lastTelemetryAge;
  final int sensorCount;
  final int staleSensorCount;
  final int activeAlarmCount;
  final int failedCommandCount;
  final String twinSyncStatus;
  final double healthScore;
  final Map<String, double> components;

  const DeviceHealthMetrics({
    required this.deviceId,
    required this.deviceName,
    required this.connectionUptime,
    required this.lastTelemetryAge,
    required this.sensorCount,
    required this.staleSensorCount,
    required this.activeAlarmCount,
    required this.failedCommandCount,
    required this.twinSyncStatus,
    required this.healthScore,
    required this.components,
  });

  Map<String, dynamic> toJson() => {
    'device_id': deviceId,
    'device_name': deviceName,
    'connection_uptime_pct': connectionUptime,
    'last_telemetry_age_minutes': lastTelemetryAge.inMinutes,
    'sensor_count': sensorCount,
    'stale_sensor_count': staleSensorCount,
    'active_alarm_count': activeAlarmCount,
    'failed_command_count': failedCommandCount,
    'twin_sync_status': twinSyncStatus,
    'health_score': healthScore,
    'components': components,
  };
}

class ForecastResult {
  final List<(DateTime, double)> predictions;
  final double confidence;
  final String method;
  final String limitations;
  final List<(DateTime, double)> historical;

  const ForecastResult({
    required this.predictions,
    required this.confidence,
    required this.method,
    required this.limitations,
    required this.historical,
  });
}

class TelemetryAnalyzer {
  const TelemetryAnalyzer();

  TrendAnalysis analyzeTrend(List<TelemetryReading> readings, {String? unit}) {
    final numeric = readings.where((r) => r.valueNumeric != null).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    if (numeric.length < 5) {
      return TrendAnalysis(
        direction: TrendDirection.insufficientData,
        slope: 0,
        rSquared: 0,
        startValue: numeric.isNotEmpty ? numeric.first.valueNumeric! : 0,
        endValue: numeric.isNotEmpty ? numeric.last.valueNumeric! : 0,
        changePercent: 0,
        period: _computePeriod(readings),
        sensorKey: readings.isNotEmpty ? readings.first.sensorKey : '',
        unit: unit,
      );
    }

    final baseTime = numeric.first.recordedAt;
    final n = numeric.length;

    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
    for (final r in numeric) {
      final x = r.recordedAt.difference(baseTime).inMinutes.toDouble();
      final y = r.valueNumeric!;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    final denominator = n * sumX2 - sumX * sumX;
    final slope = denominator != 0
        ? (n * sumXY - sumX * sumY) / denominator
        : 0.0;

    final meanY = sumY / n;
    double ssTot = 0, ssRes = 0;
    final intercept = denominator != 0 ? (sumY - slope * sumX) / n : meanY;
    for (final r in numeric) {
      final x = r.recordedAt.difference(baseTime).inMinutes.toDouble();
      final y = r.valueNumeric!;
      final predicted = intercept + slope * x;
      ssTot += (y - meanY) * (y - meanY);
      ssRes += (y - predicted) * (y - predicted);
    }
    final rSquared = ssTot > 0 ? 1.0 - (ssRes / ssTot) : 0.0;

    final startVal = numeric.first.valueNumeric!;
    final endVal = numeric.last.valueNumeric!;
    final changePct = startVal != 0
        ? (endVal - startVal) / startVal * 100
        : 0.0;

    final stdDev = _stdDev(numeric.map((r) => r.valueNumeric!).toList());
    final threshold = stdDev > 0 ? stdDev * 0.01 : 0.1;

    TrendDirection direction;
    if (slope > threshold) {
      direction = TrendDirection.rising;
    } else if (slope < -threshold) {
      direction = TrendDirection.falling;
    } else {
      direction = TrendDirection.stable;
    }

    return TrendAnalysis(
      direction: direction,
      slope: slope,
      rSquared: rSquared,
      startValue: startVal,
      endValue: endVal,
      changePercent: changePct,
      period: _computePeriod(readings),
      sensorKey: numeric.first.sensorKey,
      unit: unit,
    );
  }

  List<AnomalyResult> detectAnomalies(
    List<TelemetryReading> readings, {
    double zScoreThreshold = 2.5,
  }) {
    final numeric = readings.where((r) => r.valueNumeric != null).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    if (numeric.length < 5) return [];

    final values = numeric.map((r) => r.valueNumeric!).toList();
    final mean = values.fold(0.0, (a, b) => a + b) / values.length;
    final stdDev = _stdDev(values);

    if (stdDev == 0) return [];

    final anomalies = <AnomalyResult>[];
    final sensorKey = numeric.first.sensorKey;

    for (int i = 0; i < numeric.length; i++) {
      final v = numeric[i].valueNumeric!;
      final zScore = (v - mean).abs() / stdDev;

      if (zScore > zScoreThreshold) {
        anomalies.add(
          AnomalyResult(
            type: v > mean ? AnomalyType.spike : AnomalyType.drop,
            value: v,
            expectedMin: mean - zScoreThreshold * stdDev,
            expectedMax: mean + zScoreThreshold * stdDev,
            timestamp: numeric[i].recordedAt,
            sensorKey: sensorKey,
            severity: zScore > 4 ? 'high' : (zScore > 3 ? 'medium' : 'low'),
            description:
                '${v > mean ? "Spike" : "Drop"}: $v (expected ${(mean - zScoreThreshold * stdDev).toStringAsFixed(1)}–${(mean + zScoreThreshold * stdDev).toStringAsFixed(1)})',
          ),
        );
      }

      if (i > 0) {
        final prev = numeric[i - 1].valueNumeric!;
        final change = (v - prev).abs();
        if (change > 3 * stdDev) {
          anomalies.add(
            AnomalyResult(
              type: AnomalyType.suddenChange,
              value: v,
              expectedMin: prev - stdDev,
              expectedMax: prev + stdDev,
              timestamp: numeric[i].recordedAt,
              sensorKey: sensorKey,
              severity: change > 5 * stdDev ? 'high' : 'medium',
              description:
                  'Sudden change: ${prev.toStringAsFixed(1)} → ${v.toStringAsFixed(1)}',
            ),
          );
        }
      }

      if (i > 0) {
        final gap = numeric[i].recordedAt.difference(numeric[i - 1].recordedAt);
        final gaps = <Duration>[];
        for (int j = 1; j < numeric.length; j++) {
          gaps.add(numeric[j].recordedAt.difference(numeric[j - 1].recordedAt));
        }
        gaps.sort((a, b) => a.compareTo(b));
        final medianGap = gaps[gaps.length ~/ 2];
        if (gap > medianGap * 5 && gap.inMinutes > 5) {
          anomalies.add(
            AnomalyResult(
              type: AnomalyType.stale,
              value: v,
              expectedMin: 0,
              expectedMax: medianGap.inMinutes.toDouble(),
              timestamp: numeric[i].recordedAt,
              sensorKey: sensorKey,
              severity: gap > medianGap * 10 ? 'high' : 'low',
              description:
                  'Data gap: ${gap.inMinutes}min (expected ~${medianGap.inMinutes}min)',
            ),
          );
        }
      }
    }

    return anomalies;
  }

  DeviceHealthMetrics computeDeviceHealth({
    required Device device,
    required List<TelemetryReading> readings,
    required List<Alarm> activeAlarms,
    required List<DeviceCommand> recentCommands,
    DigitalTwinState? twinState,
  }) {
    // Connection score (30%)
    double connectionScore;
    if (device.isOnline) {
      connectionScore = 30;
    } else if (device.lastSeenAt != null) {
      final age = DateTime.now().difference(device.lastSeenAt!);
      connectionScore = age.inHours < 1 ? 15 : 0;
    } else {
      connectionScore = 0;
    }

    // Telemetry freshness (25%)
    double telemetryScore = 0;
    final sensorMap = <String, TelemetryReading>{};
    for (final r in readings) {
      sensorMap.putIfAbsent(r.sensorKey, () => r);
    }
    final sensorCount = sensorMap.length;
    int staleSensors = 0;
    if (sensorCount > 0) {
      final now = DateTime.now();
      for (final entry in sensorMap.values) {
        if (now.difference(entry.recordedAt).inMinutes > 30) {
          staleSensors++;
        }
      }
      final freshRatio = (sensorCount - staleSensors) / sensorCount;
      telemetryScore = 25 * freshRatio;
    }

    // Alarms (20%)
    double alarmScore = 20;
    for (final a in activeAlarms) {
      if (a.deviceId == device.id) {
        if (a.severity.name == 'critical') {
          alarmScore -= 20;
        } else if (a.severity.name == 'high') {
          alarmScore -= 10;
        } else if (a.severity.name == 'medium') {
          alarmScore -= 5;
        } else {
          alarmScore -= 2;
        }
      }
    }
    alarmScore = alarmScore.clamp(0, 20);

    // Commands (15%)
    double commandScore = 15;
    final failedCount = recentCommands
        .where((c) => c.status == CommandStatus.failed)
        .length;
    if (recentCommands.isNotEmpty) {
      final failRatio = failedCount / recentCommands.length;
      commandScore = 15 * (1 - failRatio);
    }

    // Twin sync (10%)
    double twinScore = 10;
    String syncStatus = 'n/a';
    if (twinState != null) {
      syncStatus = twinState.syncStatus.name;
      twinScore = switch (twinState.syncStatus) {
        TwinSyncStatus.synced => 10,
        TwinSyncStatus.pending => 5,
        TwinSyncStatus.failed => 0,
        TwinSyncStatus.stale => 0,
      };
    }

    final total =
        (connectionScore +
                telemetryScore +
                alarmScore +
                commandScore +
                twinScore)
            .clamp(0.0, 100.0);

    Duration lastTelemetryAge;
    if (readings.isNotEmpty) {
      final sorted = List<TelemetryReading>.from(readings)
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      lastTelemetryAge = DateTime.now().difference(sorted.first.recordedAt);
    } else {
      lastTelemetryAge = const Duration(days: 999);
    }

    return DeviceHealthMetrics(
      deviceId: device.id,
      deviceName: device.name,
      connectionUptime: device.isOnline ? 100 : 0,
      lastTelemetryAge: lastTelemetryAge,
      sensorCount: sensorCount,
      staleSensorCount: staleSensors,
      activeAlarmCount: activeAlarms
          .where((a) => a.deviceId == device.id)
          .length,
      failedCommandCount: failedCount,
      twinSyncStatus: syncStatus,
      healthScore: double.parse(total.toStringAsFixed(1)),
      components: {
        'connection': double.parse(connectionScore.toStringAsFixed(1)),
        'telemetry': double.parse(telemetryScore.toStringAsFixed(1)),
        'alarms': double.parse(alarmScore.toStringAsFixed(1)),
        'commands': double.parse(commandScore.toStringAsFixed(1)),
        'twin_sync': double.parse(twinScore.toStringAsFixed(1)),
      },
    );
  }

  ForecastResult simpleForecast(
    List<TelemetryReading> readings, {
    int horizonPoints = 12,
  }) {
    final numeric = readings.where((r) => r.valueNumeric != null).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    if (numeric.length < 20) {
      return ForecastResult(
        predictions: [],
        confidence: 0,
        method: 'insufficient_data',
        limitations:
            'Need at least 20 data points for forecasting. Only ${numeric.length} available.',
        historical: numeric
            .map((r) => (r.recordedAt, r.valueNumeric!))
            .toList(),
      );
    }

    final trend = analyzeTrend(readings);
    final historical = numeric
        .map((r) => (r.recordedAt, r.valueNumeric!))
        .toList();

    final avgGap =
        numeric.last.recordedAt.difference(numeric.first.recordedAt).inMinutes /
        (numeric.length - 1);

    final lastTime = numeric.last.recordedAt;
    final lastVal = numeric.last.valueNumeric!;

    final predictions = <(DateTime, double)>[];
    for (int i = 1; i <= horizonPoints; i++) {
      final futureTime = lastTime.add(Duration(minutes: (avgGap * i).round()));
      final futureVal = lastVal + trend.slope * avgGap * i;
      predictions.add((futureTime, double.parse(futureVal.toStringAsFixed(2))));
    }

    final confidence = (trend.rSquared * (1 - horizonPoints / numeric.length))
        .clamp(0.3, 1.0);

    return ForecastResult(
      predictions: predictions,
      confidence: double.parse(confidence.toStringAsFixed(3)),
      method: 'linear_extrapolation',
      limitations:
          'Linear extrapolation from ${numeric.length} historical readings. '
          'Actual values may differ significantly. '
          'R² = ${trend.rSquared.toStringAsFixed(3)}.',
      historical: historical,
    );
  }

  String _computePeriod(List<TelemetryReading> readings) {
    if (readings.length < 2) return 'unknown';
    final sorted = List<TelemetryReading>.from(readings)
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final duration = sorted.last.recordedAt.difference(sorted.first.recordedAt);
    if (duration.inDays > 0) return '${duration.inDays} days';
    if (duration.inHours > 0) return '${duration.inHours} hours';
    return '${duration.inMinutes} minutes';
  }

  double _stdDev(List<double> values) {
    if (values.length < 2) return 0;
    final mean = values.fold(0.0, (a, b) => a + b) / values.length;
    final sumSqDiff = values.fold(0.0, (a, v) => a + (v - mean) * (v - mean));
    return sqrt(sumSqDiff / (values.length - 1));
  }
}

final telemetryAnalyzerProvider = Provider<TelemetryAnalyzer>((ref) {
  return const TelemetryAnalyzer();
});
