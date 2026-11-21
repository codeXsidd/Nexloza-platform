enum HealthCheckStatus {
  healthy,
  degraded,
  down,
  unknown;

  String get displayName => switch (this) {
    healthy => 'Healthy',
    degraded => 'Degraded',
    down => 'Down',
    unknown => 'Unknown',
  };

  bool get isOk => this == healthy;

  static HealthCheckStatus fromString(String value) {
    return HealthCheckStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => HealthCheckStatus.unknown,
    );
  }
}

class ServiceHealth {
  final String name;
  final HealthCheckStatus status;
  final int? latencyMs;
  final String? message;
  final DateTime checkedAt;

  const ServiceHealth({
    required this.name,
    required this.status,
    this.latencyMs,
    this.message,
    required this.checkedAt,
  });

  factory ServiceHealth.fromJson(Map<String, dynamic> json) {
    return ServiceHealth(
      name: json['name'] as String,
      status: HealthCheckStatus.fromString(
        json['status'] as String? ?? 'unknown',
      ),
      latencyMs: json['latency_ms'] as int?,
      message: json['message'] as String?,
      checkedAt: json['checked_at'] != null
          ? DateTime.parse(json['checked_at'] as String)
          : DateTime.now(),
    );
  }
}

class AppHealthReport {
  final HealthCheckStatus overall;
  final List<ServiceHealth> services;
  final String appVersion;
  final String buildNumber;
  final DateTime generatedAt;

  const AppHealthReport({
    required this.overall,
    this.services = const [],
    this.appVersion = '1.0.0',
    this.buildNumber = '1',
    required this.generatedAt,
  });

  int get healthyCount => services.where((s) => s.status.isOk).length;
  int get totalCount => services.length;
  double get healthPercent =>
      totalCount > 0 ? healthyCount / totalCount * 100 : 0;

  static AppHealthReport defaultReport() {
    final now = DateTime.now();
    return AppHealthReport(
      overall: HealthCheckStatus.healthy,
      services: [
        ServiceHealth(
          name: 'Supabase',
          status: HealthCheckStatus.healthy,
          latencyMs: 45,
          checkedAt: now,
        ),
        ServiceHealth(
          name: 'MQTT Broker',
          status: HealthCheckStatus.healthy,
          latencyMs: 12,
          checkedAt: now,
        ),
        ServiceHealth(
          name: 'Edge Functions',
          status: HealthCheckStatus.healthy,
          latencyMs: 120,
          checkedAt: now,
        ),
        ServiceHealth(
          name: 'Storage',
          status: HealthCheckStatus.healthy,
          latencyMs: 60,
          checkedAt: now,
        ),
        ServiceHealth(
          name: 'Auth',
          status: HealthCheckStatus.healthy,
          latencyMs: 30,
          checkedAt: now,
        ),
      ],
      generatedAt: now,
    );
  }
}

enum CacheStrategy {
  none,
  memory,
  disk,
  hybrid;

  String get displayName => switch (this) {
    none => 'No Cache',
    memory => 'Memory Only',
    disk => 'Disk Only',
    hybrid => 'Memory + Disk',
  };
}

class PerformanceMetric {
  final String name;
  final double value;
  final String unit;
  final double? threshold;

  const PerformanceMetric({
    required this.name,
    required this.value,
    required this.unit,
    this.threshold,
  });

  bool get exceedsThreshold => threshold != null && value > threshold!;
}

class ErrorReport {
  final String id;
  final String message;
  final String? stackTrace;
  final String? screen;
  final DateTime occurredAt;
  final bool isFatal;

  const ErrorReport({
    required this.id,
    required this.message,
    this.stackTrace,
    this.screen,
    required this.occurredAt,
    this.isFatal = false,
  });

  factory ErrorReport.fromJson(Map<String, dynamic> json) {
    return ErrorReport(
      id: json['id'] as String,
      message: json['message'] as String,
      stackTrace: json['stack_trace'] as String?,
      screen: json['screen'] as String?,
      occurredAt: DateTime.parse(json['occurred_at'] as String),
      isFatal: json['is_fatal'] as bool? ?? false,
    );
  }
}
