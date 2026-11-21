import 'package:flutter/material.dart';

enum PushChannel {
  fcm,
  apns,
  webPush,
  email,
  sms;

  String get displayName => switch (this) {
        fcm => 'Firebase Cloud Messaging',
        apns => 'Apple Push Notification',
        webPush => 'Web Push',
        email => 'Email',
        sms => 'SMS',
      };

  IconData get icon => switch (this) {
        fcm => Icons.android,
        apns => Icons.apple,
        webPush => Icons.web,
        email => Icons.email,
        sms => Icons.sms,
      };

  static PushChannel fromString(String value) {
    return PushChannel.values.firstWhere(
      (c) => c.name == value,
      orElse: () => PushChannel.fcm,
    );
  }
}

enum PushPriority {
  low,
  normal,
  high,
  critical;

  String get displayName => switch (this) {
        low => 'Low',
        normal => 'Normal',
        high => 'High',
        critical => 'Critical',
      };

  static PushPriority fromString(String value) {
    return PushPriority.values.firstWhere(
      (p) => p.name == value,
      orElse: () => PushPriority.normal,
    );
  }
}

class PushNotification {
  final String id;
  final String projectId;
  final String title;
  final String? body;
  final PushChannel channel;
  final PushPriority priority;
  final List<String> targetDeviceTokens;
  final String? targetTopic;
  final Map<String, dynamic> data;
  final DateTime? sentAt;
  final int deliveredCount;
  final int failedCount;
  final DateTime createdAt;

  const PushNotification({
    required this.id,
    required this.projectId,
    required this.title,
    this.body,
    required this.channel,
    required this.priority,
    this.targetDeviceTokens = const [],
    this.targetTopic,
    this.data = const {},
    this.sentAt,
    this.deliveredCount = 0,
    this.failedCount = 0,
    required this.createdAt,
  });

  factory PushNotification.fromJson(Map<String, dynamic> json) {
    return PushNotification(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      title: json['title'] as String,
      body: json['body'] as String?,
      channel: PushChannel.fromString(json['channel'] as String? ?? 'fcm'),
      priority:
          PushPriority.fromString(json['priority'] as String? ?? 'normal'),
      targetDeviceTokens: (json['target_device_tokens'] as List?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      targetTopic: json['target_topic'] as String?,
      data: json['data'] as Map<String, dynamic>? ?? {},
      sentAt: json['sent_at'] != null
          ? DateTime.parse(json['sent_at'] as String)
          : null,
      deliveredCount: json['delivered_count'] as int? ?? 0,
      failedCount: json['failed_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  int get totalTargets => deliveredCount + failedCount;

  double get deliveryRate =>
      totalTargets > 0 ? deliveredCount / totalTargets : 0;
}

class DeviceToken {
  final String id;
  final String userId;
  final String token;
  final String platform;
  final String? appVersion;
  final DateTime createdAt;
  final DateTime lastUsed;

  const DeviceToken({
    required this.id,
    required this.userId,
    required this.token,
    required this.platform,
    this.appVersion,
    required this.createdAt,
    required this.lastUsed,
  });

  factory DeviceToken.fromJson(Map<String, dynamic> json) {
    return DeviceToken(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      token: json['token'] as String,
      platform: json['platform'] as String,
      appVersion: json['app_version'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      lastUsed: DateTime.parse(json['last_used'] as String),
    );
  }
}
