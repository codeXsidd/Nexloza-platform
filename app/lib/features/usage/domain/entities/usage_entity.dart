enum UsageMetric {
  apiCalls,
  mqttMessages,
  storageBytes,
  telemetryPoints,
  deviceCount,
  automationRuns,
  aiQueries;

  String get displayName => switch (this) {
        apiCalls => 'API Calls',
        mqttMessages => 'MQTT Messages',
        storageBytes => 'Storage',
        telemetryPoints => 'Telemetry Points',
        deviceCount => 'Devices',
        automationRuns => 'Automation Runs',
        aiQueries => 'AI Queries',
      };

  String get unit => switch (this) {
        apiCalls => 'calls',
        mqttMessages => 'msgs',
        storageBytes => 'bytes',
        telemetryPoints => 'points',
        deviceCount => 'devices',
        automationRuns => 'runs',
        aiQueries => 'queries',
      };

  static UsageMetric fromString(String value) {
    return UsageMetric.values.firstWhere(
      (m) => m.name == value,
      orElse: () => UsageMetric.apiCalls,
    );
  }
}

enum UsagePeriod {
  daily,
  weekly,
  monthly;

  String get displayName => switch (this) {
        daily => 'Daily',
        weekly => 'Weekly',
        monthly => 'Monthly',
      };
}

class UsageRecord {
  final String id;
  final String organizationId;
  final UsageMetric metric;
  final double value;
  final UsagePeriod period;
  final DateTime periodStart;
  final DateTime periodEnd;

  const UsageRecord({
    required this.id,
    required this.organizationId,
    required this.metric,
    required this.value,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
  });

  factory UsageRecord.fromJson(Map<String, dynamic> json) {
    return UsageRecord(
      id: json['id'] as String,
      organizationId: json['organization_id'] as String,
      metric: UsageMetric.fromString(json['metric'] as String),
      value: (json['value'] as num).toDouble(),
      period: UsagePeriod.values.firstWhere(
        (p) => p.name == json['period'],
        orElse: () => UsagePeriod.daily,
      ),
      periodStart: DateTime.parse(json['period_start'] as String),
      periodEnd: DateTime.parse(json['period_end'] as String),
    );
  }

  String get formattedValue {
    if (metric == UsageMetric.storageBytes) {
      if (value < 1024) return '${value.toStringAsFixed(0)} B';
      if (value < 1024 * 1024) {
        return '${(value / 1024).toStringAsFixed(1)} KB';
      }
      if (value < 1024 * 1024 * 1024) {
        return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
      return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toStringAsFixed(0);
  }
}

class UsageSummary {
  final String organizationId;
  final List<UsageRecord> records;

  const UsageSummary({
    required this.organizationId,
    this.records = const [],
  });

  double _sumFor(UsageMetric metric) =>
      records.where((r) => r.metric == metric).fold(0.0, (s, r) => s + r.value);

  double get totalApiCalls => _sumFor(UsageMetric.apiCalls);
  double get totalMqttMessages => _sumFor(UsageMetric.mqttMessages);
  double get totalStorageBytes => _sumFor(UsageMetric.storageBytes);
  double get totalDevices => _sumFor(UsageMetric.deviceCount);
  double get totalTelemetryPoints => _sumFor(UsageMetric.telemetryPoints);
  double get totalAutomationRuns => _sumFor(UsageMetric.automationRuns);
  double get totalAiQueries => _sumFor(UsageMetric.aiQueries);
}
