import 'package:flutter/material.dart';

enum TwoFactorMethod {
  totp,
  sms,
  email;

  String get displayName => switch (this) {
        totp => 'Authenticator App',
        sms => 'SMS',
        email => 'Email',
      };

  IconData get icon => switch (this) {
        totp => Icons.security,
        sms => Icons.sms,
        email => Icons.email,
      };

  static TwoFactorMethod fromString(String value) {
    return TwoFactorMethod.values.firstWhere(
      (m) => m.name == value,
      orElse: () => TwoFactorMethod.totp,
    );
  }
}

enum SessionStatus {
  active,
  expired,
  revoked;

  String get displayName => switch (this) {
        active => 'Active',
        expired => 'Expired',
        revoked => 'Revoked',
      };

  static SessionStatus fromString(String value) {
    return SessionStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => SessionStatus.active,
    );
  }
}

class TwoFactorConfig {
  final bool isEnabled;
  final TwoFactorMethod method;
  final DateTime? enabledAt;
  final DateTime? lastVerifiedAt;

  const TwoFactorConfig({
    this.isEnabled = false,
    this.method = TwoFactorMethod.totp,
    this.enabledAt,
    this.lastVerifiedAt,
  });

  factory TwoFactorConfig.fromJson(Map<String, dynamic> json) {
    return TwoFactorConfig(
      isEnabled: json['is_enabled'] as bool? ?? false,
      method: TwoFactorMethod.fromString(json['method'] as String? ?? 'totp'),
      enabledAt: json['enabled_at'] != null
          ? DateTime.parse(json['enabled_at'] as String)
          : null,
      lastVerifiedAt: json['last_verified_at'] != null
          ? DateTime.parse(json['last_verified_at'] as String)
          : null,
    );
  }
}

class UserSession {
  final String id;
  final String userId;
  final String? ipAddress;
  final String? userAgent;
  final String? deviceInfo;
  final SessionStatus status;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final DateTime? expiresAt;
  final bool isCurrent;

  const UserSession({
    required this.id,
    required this.userId,
    this.ipAddress,
    this.userAgent,
    this.deviceInfo,
    required this.status,
    required this.createdAt,
    required this.lastActiveAt,
    this.expiresAt,
    this.isCurrent = false,
  });

  factory UserSession.fromJson(Map<String, dynamic> json,
      {bool isCurrent = false}) {
    return UserSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      ipAddress: json['ip_address'] as String?,
      userAgent: json['user_agent'] as String?,
      deviceInfo: json['device_info'] as String?,
      status: SessionStatus.fromString(json['status'] as String? ?? 'active'),
      createdAt: DateTime.parse(json['created_at'] as String),
      lastActiveAt: DateTime.parse(
          json['last_active_at'] as String? ?? json['created_at'] as String),
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      isCurrent: isCurrent,
    );
  }

  String get deviceDisplay {
    if (deviceInfo != null) return deviceInfo!;
    if (userAgent != null) {
      if (userAgent!.contains('Android')) return 'Android';
      if (userAgent!.contains('iPhone') || userAgent!.contains('iPad')) {
        return 'iOS';
      }
      if (userAgent!.contains('Windows')) return 'Windows';
      if (userAgent!.contains('Mac')) return 'macOS';
      if (userAgent!.contains('Linux')) return 'Linux';
    }
    return 'Unknown Device';
  }

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);
}

enum GdprAction {
  export,
  delete,
  anonymize,
  consent;

  String get displayName => switch (this) {
        export => 'Export My Data',
        delete => 'Delete My Account',
        anonymize => 'Anonymize Data',
        consent => 'Manage Consent',
      };

  String get description => switch (this) {
        export => 'Download all your personal data in JSON format',
        delete =>
            'Permanently delete your account and all associated data',
        anonymize =>
            'Replace personal identifiers with anonymous placeholders',
        consent => 'Review and update your data processing consent',
      };

  static GdprAction fromString(String value) {
    return GdprAction.values.firstWhere(
      (a) => a.name == value,
      orElse: () => GdprAction.export,
    );
  }
}

class GdprRequest {
  final String id;
  final String userId;
  final GdprAction action;
  final String status;
  final DateTime requestedAt;
  final DateTime? completedAt;

  const GdprRequest({
    required this.id,
    required this.userId,
    required this.action,
    required this.status,
    required this.requestedAt,
    this.completedAt,
  });

  factory GdprRequest.fromJson(Map<String, dynamic> json) {
    return GdprRequest(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      action: GdprAction.fromString(json['action'] as String),
      status: json['status'] as String? ?? 'pending',
      requestedAt: DateTime.parse(json['requested_at'] as String),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
    );
  }

  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';
}

class SecurityScore {
  final bool has2fa;
  final bool hasStrongPassword;
  final bool hasRecentPasswordChange;
  final int activeSessions;
  final bool hasApiKeyRotation;

  const SecurityScore({
    this.has2fa = false,
    this.hasStrongPassword = false,
    this.hasRecentPasswordChange = false,
    this.activeSessions = 0,
    this.hasApiKeyRotation = false,
  });

  int get score {
    var s = 0;
    if (has2fa) s += 30;
    if (hasStrongPassword) s += 25;
    if (hasRecentPasswordChange) s += 15;
    if (activeSessions <= 3) s += 15;
    if (hasApiKeyRotation) s += 15;
    return s;
  }

  String get grade {
    if (score >= 90) return 'A';
    if (score >= 75) return 'B';
    if (score >= 50) return 'C';
    if (score >= 25) return 'D';
    return 'F';
  }
}
