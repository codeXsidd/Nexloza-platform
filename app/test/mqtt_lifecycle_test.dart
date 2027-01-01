import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:nexloza/core/constants/mqtt_constants.dart';
import 'package:nexloza/core/services/mqtt_service.dart';
import 'package:nexloza/features/devices/data/command_repository.dart';
import 'package:nexloza/features/devices/domain/entities/device_command_entity.dart';
import 'package:nexloza/features/devices/presentation/providers/device_mqtt_provider.dart';
import 'package:nexloza/shared/models/result.dart';

class _FakeMqttService extends MqttService {
  final _fakeMessages = StreamController<NexlozaMqttMessage>.broadcast();
  final _fakeStatus = StreamController<MqttConnectionStatus>.broadcast();
  MqttConnectionStatus _fakeState = MqttConnectionStatus.disconnected;

  String? lastHost;
  int? lastPort;
  String? lastClientId;
  String? lastUsername;
  String? lastPassword;
  bool? lastUseTls;
  final List<String> subscribedTopics = [];
  final List<String> unsubscribedTopics = [];
  int connectCalls = 0;

  @override
  MqttConnectionStatus get status => _fakeState;

  @override
  Stream<NexlozaMqttMessage> get messageStream => _fakeMessages.stream;

  @override
  Stream<MqttConnectionStatus> get statusStream => _fakeStatus.stream;

  @override
  Future<bool> connect({
    required String host,
    required int port,
    required String clientId,
    String? username,
    String? password,
    bool useTls = false,
  }) async {
    connectCalls++;
    lastHost = host;
    lastPort = port;
    lastClientId = clientId;
    lastUsername = username;
    lastPassword = password;
    lastUseTls = useTls;
    _fakeState = MqttConnectionStatus.connected;
    _fakeStatus.add(_fakeState);
    return true;
  }

  @override
  void subscribe(String topic, {MqttQos qos = MqttQos.atLeastOnce}) {
    subscribedTopics.add(topic);
  }

  @override
  void unsubscribe(String topic) {
    unsubscribedTopics.add(topic);
  }

  void emitMessage(String topic, String payload) {
    _fakeMessages.add(
      NexlozaMqttMessage(
        topic: topic,
        payload: payload,
        receivedAt: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _fakeMessages.close();
    _fakeStatus.close();
  }
}

class _RecordedAck {
  final String commandId;
  final CommandStatus status;
  final String? errorMessage;

  _RecordedAck(this.commandId, this.status, this.errorMessage);
}

class _FakeCommandRepository implements CommandRepository {
  final List<_RecordedAck> acks = [];

  @override
  Future<Result<void>> updateCommandStatus(
    String commandId,
    CommandStatus status, {
    String? errorMessage,
  }) async {
    acks.add(_RecordedAck(commandId, status, errorMessage));
    return Result.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeMqttService mqtt;
  late _FakeCommandRepository commands;
  late DeviceMqttController controller;

  setUp(() {
    mqtt = _FakeMqttService();
    commands = _FakeCommandRepository();
    controller = DeviceMqttController(mqtt, commands);
  });

  tearDown(() async {
    await controller.dispose();
    mqtt.dispose();
  });

  test('passes credentials and TLS settings to MqttService.connect', () async {
    final ok = await controller.connectForDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
      host: 'broker.example.com',
      port: 8883,
      username: 'device_user',
      password: 'secret_password',
      useTls: true,
    );

    expect(ok, isTrue);
    expect(mqtt.connectCalls, 1);
    expect(mqtt.lastHost, 'broker.example.com');
    expect(mqtt.lastPort, 8883);
    expect(mqtt.lastUsername, 'device_user');
    expect(mqtt.lastPassword, 'secret_password');
    expect(mqtt.lastUseTls, isTrue);
    expect(controller.activeSubscriptionCount, 1);
  });

  test('rejects partial or empty credentials and invalid scope', () async {
    expect(
      await controller.connectForDevice(
        organizationId: 'org-1',
        projectId: 'proj-1',
        deviceId: 'dev-1',
        username: 'user-only',
      ),
      isFalse,
    );
    expect(
      await controller.connectForDevice(
        organizationId: 'org-1',
        projectId: 'proj-1',
        deviceId: 'dev-1',
        username: '   ',
        password: 'pw',
      ),
      isFalse,
    );
    expect(
      await controller.connectForDevice(
        organizationId: '',
        projectId: 'proj-1',
        deviceId: 'dev-1',
      ),
      isFalse,
    );
    expect(mqtt.connectCalls, 0);
  });

  test('does not duplicate listeners or ack processing on reconnect', () async {
    await controller.connectForDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
      username: 'device_user',
      password: 'device_password',
    );
    await controller.connectForDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
      username: 'device_user',
      password: 'device_password',
    );

    expect(controller.activeSubscriptionCount, 1);
    expect(mqtt.subscribedTopics.length, 4);

    final topic = MqttConstants.commandAckTopic('org-1', 'proj-1', 'dev-1');
    mqtt.emitMessage(
      topic,
      jsonEncode({'command_id': 'cmd-1', 'success': true}),
    );
    await Future<void>.delayed(Duration.zero);

    expect(commands.acks.length, 1);
    expect(commands.acks.first.commandId, 'cmd-1');
    expect(commands.acks.first.status, CommandStatus.executed);
  });

  test('ignores ack messages from other projects or devices', () async {
    await controller.connectForDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
      username: 'device_user',
      password: 'device_password',
    );

    final otherTopic = MqttConstants.commandAckTopic(
      'org-1',
      'proj-2',
      'dev-9',
    );
    mqtt.emitMessage(
      otherTopic,
      jsonEncode({'command_id': 'cmd-other', 'success': true}),
    );
    await Future<void>.delayed(Duration.zero);

    expect(commands.acks, isEmpty);
  });

  test('cancels ack listener on disconnectFromDevice', () async {
    await controller.connectForDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
      username: 'device_user',
      password: 'device_password',
    );
    await controller.disconnectFromDevice(
      organizationId: 'org-1',
      projectId: 'proj-1',
      deviceId: 'dev-1',
    );

    expect(controller.activeSubscriptionCount, 0);
    expect(mqtt.unsubscribedTopics.length, 4);

    final topic = MqttConstants.commandAckTopic('org-1', 'proj-1', 'dev-1');
    mqtt.emitMessage(
      topic,
      jsonEncode({'command_id': 'cmd-after-disconnect', 'success': true}),
    );
    await Future<void>.delayed(Duration.zero);

    expect(commands.acks, isEmpty);
  });

  test('MqttService rejects partial credentials without throwing', () async {
    final service = MqttService();
    addTearDown(service.dispose);

    final result = await service.connect(
      host: 'localhost',
      port: 1883,
      clientId: 'test-client',
      username: 'only-user',
    );

    expect(result, isFalse);
    expect(service.status, MqttConnectionStatus.error);
  });
}
