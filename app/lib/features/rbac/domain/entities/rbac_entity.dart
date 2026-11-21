enum PlatformRole {
  superAdmin,
  orgOwner,
  orgAdmin,
  projectAdmin,
  projectEditor,
  projectViewer,
  deviceOperator;

  String get displayName => switch (this) {
        superAdmin => 'Super Admin',
        orgOwner => 'Organization Owner',
        orgAdmin => 'Organization Admin',
        projectAdmin => 'Project Admin',
        projectEditor => 'Project Editor',
        projectViewer => 'Project Viewer',
        deviceOperator => 'Device Operator',
      };

  int get level => switch (this) {
        superAdmin => 100,
        orgOwner => 90,
        orgAdmin => 80,
        projectAdmin => 70,
        projectEditor => 50,
        projectViewer => 20,
        deviceOperator => 30,
      };

  bool outranks(PlatformRole other) => level > other.level;

  static PlatformRole fromString(String value) {
    return PlatformRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => PlatformRole.projectViewer,
    );
  }
}

enum Permission {
  readDevices,
  writeDevices,
  readTelemetry,
  manageRules,
  manageAlarms,
  manageUsers,
  manageBilling,
  manageIntegrations,
  deployFirmware,
  exportData,
  viewAudit,
  manageFleet;

  String get displayName => switch (this) {
        readDevices => 'Read Devices',
        writeDevices => 'Write Devices',
        readTelemetry => 'Read Telemetry',
        manageRules => 'Manage Rules',
        manageAlarms => 'Manage Alarms',
        manageUsers => 'Manage Users',
        manageBilling => 'Manage Billing',
        manageIntegrations => 'Manage Integrations',
        deployFirmware => 'Deploy Firmware',
        exportData => 'Export Data',
        viewAudit => 'View Audit Log',
        manageFleet => 'Manage Fleet',
      };
}

class RoleAssignment {
  final String id;
  final String userId;
  final String? userName;
  final String? email;
  final PlatformRole role;
  final String resourceType;
  final String resourceId;
  final DateTime grantedAt;
  final String? grantedBy;

  const RoleAssignment({
    required this.id,
    required this.userId,
    this.userName,
    this.email,
    required this.role,
    required this.resourceType,
    required this.resourceId,
    required this.grantedAt,
    this.grantedBy,
  });

  factory RoleAssignment.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    return RoleAssignment(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      userName: profile?['full_name'] as String?,
      email: profile?['email'] as String?,
      role: PlatformRole.fromString(json['role'] as String),
      resourceType: json['resource_type'] as String,
      resourceId: json['resource_id'] as String,
      grantedAt: DateTime.parse(json['granted_at'] as String),
      grantedBy: json['granted_by'] as String?,
    );
  }
}

abstract final class RolePermissionMatrix {
  static Set<Permission> permissionsFor(PlatformRole role) => switch (role) {
        PlatformRole.superAdmin => Permission.values.toSet(),
        PlatformRole.orgOwner => Permission.values.toSet()
          ..remove(Permission.manageBilling),
        PlatformRole.orgAdmin => {
            Permission.readDevices,
            Permission.writeDevices,
            Permission.readTelemetry,
            Permission.manageRules,
            Permission.manageAlarms,
            Permission.manageUsers,
            Permission.manageIntegrations,
            Permission.deployFirmware,
            Permission.exportData,
            Permission.viewAudit,
            Permission.manageFleet,
          },
        PlatformRole.projectAdmin => {
            Permission.readDevices,
            Permission.writeDevices,
            Permission.readTelemetry,
            Permission.manageRules,
            Permission.manageAlarms,
            Permission.manageIntegrations,
            Permission.deployFirmware,
            Permission.exportData,
            Permission.viewAudit,
            Permission.manageFleet,
          },
        PlatformRole.projectEditor => {
            Permission.readDevices,
            Permission.writeDevices,
            Permission.readTelemetry,
            Permission.manageRules,
            Permission.manageAlarms,
            Permission.exportData,
          },
        PlatformRole.deviceOperator => {
            Permission.readDevices,
            Permission.writeDevices,
            Permission.readTelemetry,
          },
        PlatformRole.projectViewer => {
            Permission.readDevices,
            Permission.readTelemetry,
          },
      };

  static bool hasPermission(PlatformRole role, Permission permission) =>
      permissionsFor(role).contains(permission);
}
