enum ProvisioningStatus {
  pending,
  approved,
  provisioned,
  rejected,
  revoked;

  String get displayName => switch (this) {
    pending => 'Pending',
    approved => 'Approved',
    provisioned => 'Provisioned',
    rejected => 'Rejected',
    revoked => 'Revoked',
  };

  static ProvisioningStatus fromString(String value) => ProvisioningStatus
      .values
      .firstWhere((s) => s.name == value, orElse: () => pending);
}

enum ProvisioningMethod {
  manual,
  qrCode,
  certificate,
  token,
  bulkImport;

  String get displayName => switch (this) {
    manual => 'Manual',
    qrCode => 'QR Code',
    certificate => 'Certificate',
    token => 'Token',
    bulkImport => 'Bulk Import',
  };

  static ProvisioningMethod fromString(String value) => ProvisioningMethod
      .values
      .firstWhere((m) => m.name == value, orElse: () => manual);
}

class ProvisioningRequest {
  final String id;
  final String projectId;
  final String deviceName;
  final String deviceType;
  final ProvisioningMethod method;
  final ProvisioningStatus status;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? approvedBy;

  const ProvisioningRequest({
    required this.id,
    required this.projectId,
    required this.deviceName,
    required this.deviceType,
    this.method = ProvisioningMethod.manual,
    this.status = ProvisioningStatus.pending,
    this.metadata = const {},
    required this.createdAt,
    this.approvedAt,
    this.approvedBy,
  });

  factory ProvisioningRequest.fromJson(Map<String, dynamic> json) =>
      ProvisioningRequest(
        id: json['id'] as String,
        projectId: json['project_id'] as String,
        deviceName: json['device_name'] as String,
        deviceType: json['device_type'] as String,
        method: ProvisioningMethod.fromString(
          json['method'] as String? ?? 'manual',
        ),
        status: ProvisioningStatus.fromString(
          json['status'] as String? ?? 'pending',
        ),
        metadata: json['metadata'] as Map<String, dynamic>? ?? {},
        createdAt: DateTime.parse(json['created_at'] as String),
        approvedAt: json['approved_at'] != null
            ? DateTime.parse(json['approved_at'] as String)
            : null,
        approvedBy: json['approved_by'] as String?,
      );
}

class ProvisioningTemplate {
  final String id;
  final String projectId;
  final String name;
  final String deviceType;
  final Map<String, dynamic> defaultMetadata;
  final bool autoApprove;
  final DateTime createdAt;

  const ProvisioningTemplate({
    required this.id,
    required this.projectId,
    required this.name,
    required this.deviceType,
    this.defaultMetadata = const {},
    this.autoApprove = false,
    required this.createdAt,
  });

  factory ProvisioningTemplate.fromJson(Map<String, dynamic> json) =>
      ProvisioningTemplate(
        id: json['id'] as String,
        projectId: json['project_id'] as String,
        name: json['name'] as String,
        deviceType: json['device_type'] as String,
        defaultMetadata:
            json['default_metadata'] as Map<String, dynamic>? ?? {},
        autoApprove: json['auto_approve'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
