enum ScheduleFrequency {
  once,
  hourly,
  daily,
  weekly,
  monthly,
  cron;

  String get displayName => switch (this) {
        once => 'Once',
        hourly => 'Hourly',
        daily => 'Daily',
        weekly => 'Weekly',
        monthly => 'Monthly',
        cron => 'Cron Expression',
      };

  static ScheduleFrequency fromString(String value) {
    return ScheduleFrequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => ScheduleFrequency.once,
    );
  }
}

enum ScheduleStatus {
  active,
  paused,
  completed,
  expired;

  String get displayName => switch (this) {
        active => 'Active',
        paused => 'Paused',
        completed => 'Completed',
        expired => 'Expired',
      };

  bool get isRunnable => this == active;

  static ScheduleStatus fromString(String value) {
    return ScheduleStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ScheduleStatus.active,
    );
  }
}

class ScheduledTask {
  final String id;
  final String projectId;
  final String name;
  final String? description;
  final ScheduleFrequency frequency;
  final String? cronExpression;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final ScheduleStatus status;
  final String taskType;
  final Map<String, dynamic> taskConfig;
  final DateTime createdAt;

  const ScheduledTask({
    required this.id,
    required this.projectId,
    required this.name,
    this.description,
    required this.frequency,
    this.cronExpression,
    this.nextRunAt,
    this.lastRunAt,
    required this.status,
    required this.taskType,
    this.taskConfig = const {},
    required this.createdAt,
  });

  factory ScheduledTask.fromJson(Map<String, dynamic> json) {
    return ScheduledTask(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      frequency:
          ScheduleFrequency.fromString(json['frequency'] as String? ?? 'once'),
      cronExpression: json['cron_expression'] as String?,
      nextRunAt: json['next_run_at'] != null
          ? DateTime.parse(json['next_run_at'] as String)
          : null,
      lastRunAt: json['last_run_at'] != null
          ? DateTime.parse(json['last_run_at'] as String)
          : null,
      status:
          ScheduleStatus.fromString(json['status'] as String? ?? 'active'),
      taskType: json['task_type'] as String,
      taskConfig: json['task_config'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'project_id': projectId,
        'name': name,
        if (description != null) 'description': description,
        'frequency': frequency.name,
        if (cronExpression != null) 'cron_expression': cronExpression,
        if (nextRunAt != null) 'next_run_at': nextRunAt!.toIso8601String(),
        'status': status.name,
        'task_type': taskType,
        'task_config': taskConfig,
      };
}

class ScheduleExecution {
  final String id;
  final String scheduleId;
  final DateTime executedAt;
  final int? durationMs;
  final bool success;
  final Map<String, dynamic>? result;
  final String? errorMessage;

  const ScheduleExecution({
    required this.id,
    required this.scheduleId,
    required this.executedAt,
    this.durationMs,
    this.success = true,
    this.result,
    this.errorMessage,
  });

  factory ScheduleExecution.fromJson(Map<String, dynamic> json) {
    return ScheduleExecution(
      id: json['id'] as String,
      scheduleId: json['schedule_id'] as String,
      executedAt: DateTime.parse(json['executed_at'] as String),
      durationMs: json['duration_ms'] as int?,
      success: json['success'] as bool? ?? true,
      result: json['result'] as Map<String, dynamic>?,
      errorMessage: json['error_message'] as String?,
    );
  }

  String get durationDisplay {
    if (durationMs == null) return '--';
    if (durationMs! < 1000) return '${durationMs}ms';
    return '${(durationMs! / 1000).toStringAsFixed(1)}s';
  }
}
