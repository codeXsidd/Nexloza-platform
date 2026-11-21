enum OtaStatus {
  pending,
  downloading,
  installing,
  completed,
  failed,
  rolledBack;

  String get displayName => switch (this) {
        pending => 'Pending',
        downloading => 'Downloading',
        installing => 'Installing',
        completed => 'Completed',
        failed => 'Failed',
        rolledBack => 'Rolled Back',
      };

  bool get isTerminal => this == completed || this == failed || this == rolledBack;

  static OtaStatus fromString(String value) {
    final v = value.replaceAll('_', '');
    return OtaStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == v.toLowerCase() ||
          s.name == value ||
          _snakeMap[value] == s,
      orElse: () => OtaStatus.pending,
    );
  }

  static const _snakeMap = {
    'rolled_back': OtaStatus.rolledBack,
  };
}

class FirmwareVersion {
  final String id;
  final String? projectId;
  final String deviceType;
  final String version;
  final String? description;
  final String? fileUrl;
  final String? fileHash;
  final int? fileSize;
  final bool isStable;
  final DateTime createdAt;

  const FirmwareVersion({
    required this.id,
    this.projectId,
    required this.deviceType,
    required this.version,
    this.description,
    this.fileUrl,
    this.fileHash,
    this.fileSize,
    this.isStable = false,
    required this.createdAt,
  });

  factory FirmwareVersion.fromJson(Map<String, dynamic> json) {
    return FirmwareVersion(
      id: json['id'] as String,
      projectId: json['project_id'] as String?,
      deviceType: json['device_type'] as String,
      version: json['version'] as String,
      description: json['description'] as String?,
      fileUrl: json['file_url'] as String?,
      fileHash: json['file_hash'] as String?,
      fileSize: json['file_size'] as int?,
      isStable: json['is_stable'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  String get fileSizeDisplay {
    if (fileSize == null) return '--';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class OtaDeployment {
  final String id;
  final String firmwareVersionId;
  final String? deviceId;
  final String? deviceGroupId;
  final OtaStatus status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? errorMessage;
  final DateTime createdAt;
  final FirmwareVersion? firmwareVersion;

  const OtaDeployment({
    required this.id,
    required this.firmwareVersionId,
    this.deviceId,
    this.deviceGroupId,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.errorMessage,
    required this.createdAt,
    this.firmwareVersion,
  });

  factory OtaDeployment.fromJson(Map<String, dynamic> json) {
    final fwJson = json['firmware_versions'] as Map<String, dynamic>?;
    return OtaDeployment(
      id: json['id'] as String,
      firmwareVersionId: json['firmware_version_id'] as String,
      deviceId: json['device_id'] as String?,
      deviceGroupId: json['device_group_id'] as String?,
      status: OtaStatus.fromString(json['status'] as String? ?? 'pending'),
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      errorMessage: json['error_message'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      firmwareVersion:
          fwJson != null ? FirmwareVersion.fromJson(fwJson) : null,
    );
  }

  bool get isGroupDeploy => deviceGroupId != null;

  Duration? get duration {
    if (startedAt == null) return null;
    final end = completedAt ?? DateTime.now();
    return end.difference(startedAt!);
  }
}
