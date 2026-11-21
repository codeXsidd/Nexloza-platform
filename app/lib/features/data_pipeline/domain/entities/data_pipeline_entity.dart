enum PipelineStageType {
  ingest,
  transform,
  filter,
  enrich,
  route,
  store,
  webhook;

  String get displayName => switch (this) {
        ingest => 'Ingest',
        transform => 'Transform',
        filter => 'Filter',
        enrich => 'Enrich',
        route => 'Route',
        store => 'Store',
        webhook => 'Webhook',
      };

  static PipelineStageType fromString(String value) {
    return PipelineStageType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => PipelineStageType.ingest,
    );
  }
}

enum PipelineStatus {
  active,
  paused,
  error,
  draft;

  String get displayName => switch (this) {
        active => 'Active',
        paused => 'Paused',
        error => 'Error',
        draft => 'Draft',
      };

  bool get isRunning => this == active;

  static PipelineStatus fromString(String value) {
    return PipelineStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => PipelineStatus.draft,
    );
  }
}

class PipelineStage {
  final String id;
  final PipelineStageType type;
  final Map<String, dynamic> config;
  final int position;

  const PipelineStage({
    required this.id,
    required this.type,
    this.config = const {},
    required this.position,
  });

  String get displayName => '${position + 1}. ${type.displayName}';

  factory PipelineStage.fromJson(Map<String, dynamic> json) {
    return PipelineStage(
      id: json['id'] as String? ?? '',
      type: PipelineStageType.fromString(json['type'] as String? ?? 'ingest'),
      config: json['config'] as Map<String, dynamic>? ?? {},
      position: json['position'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'config': config,
        'position': position,
      };
}

class DataPipeline {
  final String id;
  final String projectId;
  final String name;
  final String? description;
  final List<PipelineStage> stages;
  final PipelineStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DataPipeline({
    required this.id,
    required this.projectId,
    required this.name,
    this.description,
    this.stages = const [],
    this.status = PipelineStatus.draft,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DataPipeline.fromJson(Map<String, dynamic> json) {
    final stagesJson = json['stages'] as List? ?? [];
    return DataPipeline(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      stages: stagesJson
          .map((s) => PipelineStage.fromJson(s as Map<String, dynamic>))
          .toList(),
      status: PipelineStatus.fromString(json['status'] as String? ?? 'draft'),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'name': name,
        'description': description,
        'stages': stages.map((s) => s.toJson()).toList(),
        'status': status.name,
      };
}
