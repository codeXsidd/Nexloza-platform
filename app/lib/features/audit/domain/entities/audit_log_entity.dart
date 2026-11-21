enum AuditAction {
  create,
  update,
  delete,
  login,
  logout,
  invite,
  deploy,
  command,
  export,
  configChange;

  String get displayName => switch (this) {
        create => 'Created',
        update => 'Updated',
        delete => 'Deleted',
        login => 'Logged In',
        logout => 'Logged Out',
        invite => 'Invited',
        deploy => 'Deployed',
        command => 'Sent Command',
        export => 'Exported',
        configChange => 'Config Changed',
      };

  static AuditAction fromString(String value) {
    return AuditAction.values.firstWhere(
      (a) => a.name == value,
      orElse: () => AuditAction.update,
    );
  }
}

enum AuditResourceType {
  device,
  project,
  automation,
  rule,
  alarm,
  user,
  firmware,
  scene,
  dashboard,
  integration,
  group,
  geofence;

  String get displayName => switch (this) {
        device => 'Device',
        project => 'Project',
        automation => 'Automation',
        rule => 'Rule',
        alarm => 'Alarm',
        user => 'User',
        firmware => 'Firmware',
        scene => 'Scene',
        dashboard => 'Dashboard',
        integration => 'Integration',
        group => 'Device Group',
        geofence => 'Geofence',
      };

  static AuditResourceType fromString(String value) {
    return AuditResourceType.values.firstWhere(
      (r) => r.name == value,
      orElse: () => AuditResourceType.device,
    );
  }
}

class AuditLogEntry {
  final int id;
  final String? userId;
  final String? projectId;
  final AuditAction action;
  final AuditResourceType resourceType;
  final String? resourceId;
  final Map<String, dynamic> details;
  final String? ipAddress;
  final DateTime createdAt;
  final String? userName;

  const AuditLogEntry({
    required this.id,
    this.userId,
    this.projectId,
    required this.action,
    required this.resourceType,
    this.resourceId,
    this.details = const {},
    this.ipAddress,
    required this.createdAt,
    this.userName,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    return AuditLogEntry(
      id: json['id'] as int,
      userId: json['user_id'] as String?,
      projectId: json['project_id'] as String?,
      action: AuditAction.fromString(json['action'] as String),
      resourceType:
          AuditResourceType.fromString(json['resource_type'] as String),
      resourceId: json['resource_id'] as String?,
      details: json['details'] as Map<String, dynamic>? ?? {},
      ipAddress: json['ip_address'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      userName: profile?['full_name'] as String?,
    );
  }

  String get summary {
    final resource = details['name'] as String? ??
        details['resource_name'] as String? ??
        resourceId ??
        '';
    return '${action.displayName} ${resourceType.displayName}'
        '${resource.isNotEmpty ? ': $resource' : ''}';
  }
}
