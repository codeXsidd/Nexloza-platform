import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/mqtt_constants.dart';
import '../../../../core/services/mqtt_service.dart';
import '../../../../config/env_config.dart';
import '../../data/command_repository.dart';
import '../../domain/entities/device_command_entity.dart';

class DeviceMqttController {
  final MqttService _mqtt;
  final CommandRepository _commands;
  final Map<String, StreamSubscription<NexlozaMqttMessage>> _ackSubscriptions =
      {};
  final Set<String> _activeDeviceScopes = {};

  DeviceMqttController(this._mqtt, this._commands);

  bool get isConnected => _mqtt.status == MqttConnectionStatus.connected;

  int get activeSubscriptionCount => _ackSubscriptions.length;

  static String _scopeKey(
    String organizationId,
    String projectId,
    String deviceId,
  ) => '$organizationId/$projectId/$deviceId';

  static bool _isValidScope(
    String organizationId,
    String projectId,
    String deviceId,
  ) =>
      organizationId.trim().isNotEmpty &&
      projectId.trim().isNotEmpty &&
      deviceId.trim().isNotEmpty;

  Future<bool> connectForDevice({
    required String organizationId,
    required String projectId,
    required String deviceId,
    String? host,
    int? port,
    String? username,
    String? password,
    bool? useTls,
  }) async {
    if (!_isValidScope(organizationId, projectId, deviceId)) {
      return false;
    }

    if (username == null ||
        password == null ||
        username.trim().isEmpty ||
        password.isEmpty) {
      return false;
    }

    final scope = _scopeKey(organizationId, projectId, deviceId);

    if (isConnected) {
      if (_activeDeviceScopes.add(scope)) {
        _subscribeToDevice(organizationId, projectId, deviceId);
      }
      await _attachAckListener(organizationId, projectId, deviceId);
      return true;
    }

    final connected = await _mqtt.connect(
      host: host ?? EnvConfig.mqttHost,
      port: port ?? EnvConfig.mqttPort,
      clientId: 'nexloza_app_$deviceId',
      username: username.trim(),
      password: password,
      useTls: useTls ?? EnvConfig.mqttTls,
    );

    if (connected) {
      _activeDeviceScopes.add(scope);
      _subscribeToDevice(organizationId, projectId, deviceId);
      await _attachAckListener(organizationId, projectId, deviceId);
    }
    return connected;
  }

  void _subscribeToDevice(String orgId, String projectId, String deviceId) {
    _mqtt.subscribe(MqttConstants.telemetryTopic(orgId, projectId, deviceId));
    _mqtt.subscribe(MqttConstants.statusTopic(orgId, projectId, deviceId));
    _mqtt.subscribe(MqttConstants.commandAckTopic(orgId, projectId, deviceId));
    _mqtt.subscribe(MqttConstants.stateTopic(orgId, projectId, deviceId));
  }

  Future<void> _attachAckListener(
    String orgId,
    String projectId,
    String deviceId,
  ) async {
    final scope = _scopeKey(orgId, projectId, deviceId);
    await _ackSubscriptions.remove(scope)?.cancel();

    final ackTopic = MqttConstants.commandAckTopic(orgId, projectId, deviceId);
    _ackSubscriptions[scope] = _mqtt.messageStream.listen((msg) {
      if (msg.topic != ackTopic) return;
      try {
        final data = jsonDecode(msg.payload) as Map<String, dynamic>;
        final commandId = data['command_id'] as String?;
        final success = data['success'] as bool? ?? false;
        if (commandId != null && commandId.isNotEmpty) {
          _commands.updateCommandStatus(
            commandId,
            success ? CommandStatus.executed : CommandStatus.failed,
            errorMessage: success ? null : data['message'] as String?,
          );
        }
      } catch (_) {}
    });
  }

  Future<void> disconnectFromDevice({
    required String organizationId,
    required String projectId,
    required String deviceId,
  }) async {
    final scope = _scopeKey(organizationId, projectId, deviceId);
    await _ackSubscriptions.remove(scope)?.cancel();
    _activeDeviceScopes.remove(scope);

    _mqtt.unsubscribe(
      MqttConstants.telemetryTopic(organizationId, projectId, deviceId),
    );
    _mqtt.unsubscribe(
      MqttConstants.statusTopic(organizationId, projectId, deviceId),
    );
    _mqtt.unsubscribe(
      MqttConstants.commandAckTopic(organizationId, projectId, deviceId),
    );
    _mqtt.unsubscribe(
      MqttConstants.stateTopic(organizationId, projectId, deviceId),
    );
    await dispose();
    _mqtt.disconnect();
  }

  Future<void> dispose() async {
    final subs = _ackSubscriptions.values.toList();
    _ackSubscriptions.clear();
    _activeDeviceScopes.clear();
    for (final sub in subs) {
      await sub.cancel();
    }
  }
}

final deviceMqttControllerProvider = Provider<DeviceMqttController>((ref) {
  final controller = DeviceMqttController(
    ref.watch(mqttServiceProvider),
    ref.watch(commandRepositoryProvider),
  );
  ref.onDispose(() => unawaited(controller.dispose()));
  return controller;
});
