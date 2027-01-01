import 'package:flutter/material.dart';

enum LiveWidgetSize { small, medium, large }

class LiveWidgetConfig {
  final String deviceId;
  final String deviceName;
  final String sensorKey;
  final String? unit;
  final IconData icon;
  final double? minValue;
  final double? maxValue;
  final LiveWidgetSize size;

  const LiveWidgetConfig({
    required this.deviceId,
    required this.deviceName,
    required this.sensorKey,
    this.unit,
    this.icon = Icons.sensors,
    this.minValue,
    this.maxValue,
    this.size = LiveWidgetSize.small,
  });

  String get label => sensorKey.replaceAll('_', ' ');

  static IconData iconForSensor(String key) {
    final k = key.toLowerCase();
    if (k.contains('temp')) return Icons.thermostat;
    if (k.contains('humid')) return Icons.water_drop;
    if (k.contains('pressure')) return Icons.speed;
    if (k.contains('light') || k.contains('lux')) return Icons.wb_sunny;
    if (k.contains('motion')) return Icons.directions_run;
    if (k.contains('volt')) return Icons.bolt;
    if (k.contains('current') || k.contains('amp')) {
      return Icons.electrical_services;
    }
    if (k.contains('power') || k.contains('watt')) return Icons.power;
    if (k.contains('batter')) return Icons.battery_full;
    if (k.contains('soil')) return Icons.grass;
    if (k.contains('water') || k.contains('level')) return Icons.waves;
    if (k.contains('co2') || k.contains('gas')) return Icons.air;
    if (k.contains('speed') || k.contains('rpm')) return Icons.speed;
    if (k.contains('door') || k.contains('window')) {
      return Icons.door_front_door;
    }
    return Icons.sensors;
  }

  static String? unitForSensor(String key) {
    final k = key.toLowerCase();
    if (k.contains('temp')) return '°C';
    if (k.contains('humid')) return '%';
    if (k.contains('pressure')) return 'hPa';
    if (k.contains('light') || k.contains('lux')) return 'lx';
    if (k.contains('volt')) return 'V';
    if (k.contains('current') || k.contains('amp')) return 'A';
    if (k.contains('power') || k.contains('watt')) return 'W';
    if (k.contains('batter')) return '%';
    if (k.contains('soil') || k.contains('moisture')) return '%';
    if (k.contains('co2')) return 'ppm';
    if (k.contains('speed')) return 'rpm';
    return null;
  }
}

class LiveTelemetryValue {
  final String deviceId;
  final String sensorKey;
  final dynamic value;
  final DateTime timestamp;
  final List<TimedValue> history;

  const LiveTelemetryValue({
    required this.deviceId,
    required this.sensorKey,
    required this.value,
    required this.timestamp,
    this.history = const [],
  });

  double? get numericValue {
    if (value is num) return (value as num).toDouble();
    if (value is String) return double.tryParse(value as String);
    return null;
  }

  LiveTelemetryValue withNewValue(dynamic newVal, DateTime at) {
    final updated = [...history, TimedValue(numericValue ?? 0, at)];
    if (updated.length > 60) updated.removeRange(0, updated.length - 60);
    return LiveTelemetryValue(
      deviceId: deviceId,
      sensorKey: sensorKey,
      value: newVal,
      timestamp: at,
      history: updated,
    );
  }
}

class TimedValue {
  final double value;
  final DateTime timestamp;

  const TimedValue(this.value, this.timestamp);
}
