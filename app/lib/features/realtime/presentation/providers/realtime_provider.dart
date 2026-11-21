import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/mqtt_service.dart';
import '../../../../shared/providers/supabase_provider.dart';
import '../../domain/entities/live_widget_entity.dart';

class RealtimeState {
  final Map<String, LiveTelemetryValue> values;
  final List<LiveWidgetConfig> widgets;
  final bool isLoading;
  final MqttConnectionStatus mqttStatus;
  final String? error;

  const RealtimeState({
    this.values = const {},
    this.widgets = const [],
    this.isLoading = false,
    this.mqttStatus = MqttConnectionStatus.disconnected,
    this.error,
  });

  RealtimeState copyWith({
    Map<String, LiveTelemetryValue>? values,
    List<LiveWidgetConfig>? widgets,
    bool? isLoading,
    MqttConnectionStatus? mqttStatus,
    String? error,
  }) =>
      RealtimeState(
        values: values ?? this.values,
        widgets: widgets ?? this.widgets,
        isLoading: isLoading ?? this.isLoading,
        mqttStatus: mqttStatus ?? this.mqttStatus,
        error: error,
      );
}

class RealtimeNotifier extends StateNotifier<RealtimeState> {
  final MqttService _mqtt;
  final Ref _ref;
  StreamSubscription<NexlozaMqttMessage>? _msgSub;
  StreamSubscription<MqttConnectionStatus>? _statusSub;

  RealtimeNotifier(this._mqtt, this._ref) : super(const RealtimeState()) {
    _statusSub = _mqtt.statusStream.listen((s) {
      state = state.copyWith(mqttStatus: s);
    });
  }

  Future<void> loadDevicesForProject(String projectId) async {
    state = state.copyWith(isLoading: true);

    try {
      final client = _ref.read(supabaseClientProvider);
      final response = await client
          .from('devices')
          .select('id, name, sensor_definitions(sensor_key)')
          .eq('project_id', projectId);

      final configs = <LiveWidgetConfig>[];
      for (final device in (response as List)) {
        final deviceId = device['id'] as String;
        final deviceName = device['name'] as String;
        final sensors = device['sensor_definitions'] as List? ?? [];
        for (final sensor in sensors) {
          final key = sensor['sensor_key'] as String;
          configs.add(LiveWidgetConfig(
            deviceId: deviceId,
            deviceName: deviceName,
            sensorKey: key,
            icon: LiveWidgetConfig.iconForSensor(key),
            unit: LiveWidgetConfig.unitForSensor(key),
          ));
        }
      }

      state = state.copyWith(widgets: configs, isLoading: false);

      _subscribeMqtt(projectId);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void _subscribeMqtt(String projectId) {
    _msgSub?.cancel();
    _msgSub = _mqtt.messageStream.listen((msg) {
      _handleMessage(msg);
    });

    final topic = 'nexloza/v1/+/$projectId/+/telemetry';
    _mqtt.subscribe(topic);
  }

  void _handleMessage(NexlozaMqttMessage msg) {
    try {
      final parts = msg.topic.split('/');
      if (parts.length < 6 || parts.last != 'telemetry') return;

      final deviceId = parts[4];
      final payload = jsonDecode(msg.payload) as Map<String, dynamic>;

      final updated = Map<String, LiveTelemetryValue>.from(state.values);

      for (final entry in payload.entries) {
        final key = '$deviceId:${entry.key}';
        final existing = updated[key];
        if (existing != null) {
          updated[key] = existing.withNewValue(entry.value, msg.receivedAt);
        } else {
          updated[key] = LiveTelemetryValue(
            deviceId: deviceId,
            sensorKey: entry.key,
            value: entry.value,
            timestamp: msg.receivedAt,
          );
        }
      }

      state = state.copyWith(values: updated);
    } catch (_) {}
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}

final realtimeProvider =
    StateNotifierProvider<RealtimeNotifier, RealtimeState>((ref) {
  return RealtimeNotifier(
    ref.watch(mqttServiceProvider),
    ref,
  );
});
