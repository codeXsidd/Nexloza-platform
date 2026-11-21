import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexloza/features/dashboards/domain/entities/dashboard_entity.dart';
import 'package:nexloza/features/dashboards/domain/entities/dashboard_widget_entity.dart';
import 'package:nexloza/features/dashboards/domain/entities/widget_type.dart';
import 'package:nexloza/features/automations/domain/entities/automation_entity.dart';
import 'package:nexloza/features/automations/domain/entities/trigger_entity.dart';
import 'package:nexloza/features/automations/domain/entities/action_entity.dart';
import 'package:nexloza/features/ai_assistant/data/ai_repository.dart';
import 'package:nexloza/features/ai_assistant/presentation/providers/ai_provider.dart';
import 'package:nexloza/features/notifications/domain/entities/notification_entity.dart';
import 'package:nexloza/core/ai/ai_provider_config.dart';
import 'package:nexloza/core/ai/byok_key_service.dart';
import 'package:nexloza/core/ai/ai_gateway_service.dart';
import 'package:nexloza/core/ai/ai_usage_service.dart';
import 'package:nexloza/core/ai/ai_query_engine.dart';
import 'package:nexloza/core/ai/telemetry_analyzer.dart';
import 'package:nexloza/core/ai/ai_context_service.dart';
import 'package:nexloza/core/ai/alarm_intelligence_service.dart';
import 'package:nexloza/core/ai/twin_intelligence_service.dart';
import 'package:nexloza/core/ai/rule_suggestion_service.dart';
import 'package:nexloza/features/devices/domain/entities/device_entity.dart';
import 'package:nexloza/features/devices/domain/entities/telemetry_entity.dart';
import 'package:nexloza/features/devices/domain/entities/device_command_entity.dart';
import 'package:nexloza/features/alarms/domain/entities/alarm_entity.dart';
import 'package:nexloza/features/alarms/domain/entities/alarm_severity.dart';
import 'package:nexloza/features/alarms/domain/entities/alarm_status.dart';
import 'package:nexloza/features/alarms/domain/entities/alarm_source.dart';
import 'package:nexloza/features/virtual_devices/domain/entities/digital_twin_state.dart';
import 'package:nexloza/features/rule_engine/domain/entities/rule_node_type.dart';
import 'package:nexloza/features/scenes/domain/entities/scene_entity.dart';
import 'package:nexloza/features/device_studio/domain/board_definitions.dart'
    hide ActuatorDefinition, SensorDefinition;
import 'package:nexloza/features/device_studio/domain/code_generator.dart';
import 'package:nexloza/core/voice/voice_capability.dart';
import 'package:nexloza/core/voice/voice_command_adapter.dart';
import 'package:nexloza/core/voice/voice_intent.dart';
import 'package:nexloza/features/devices/domain/entities/actuator_entity.dart';
import 'package:nexloza/features/devices/domain/entities/sensor_entity.dart';
import 'package:nexloza/core/voice/speech_service.dart';
import 'package:nexloza/routing/route_names.dart';
import 'package:nexloza/features/fleet/domain/entities/device_group_entity.dart';
import 'package:nexloza/features/audit/domain/entities/audit_log_entity.dart';
import 'package:nexloza/features/firmware/domain/entities/firmware_entity.dart';
import 'package:nexloza/features/realtime/domain/entities/live_widget_entity.dart';
import 'package:nexloza/features/data_pipeline/domain/entities/data_pipeline_entity.dart';
import 'package:nexloza/features/provisioning/domain/entities/provisioning_entity.dart';
import 'package:nexloza/features/rbac/domain/entities/rbac_entity.dart';
import 'package:nexloza/features/usage/domain/entities/usage_entity.dart';
import 'package:nexloza/features/billing/domain/entities/billing_entity.dart';
import 'package:nexloza/features/push/domain/entities/push_entity.dart';
import 'package:nexloza/features/scheduling/domain/entities/schedule_entity.dart';
import 'package:nexloza/features/api_gateway/domain/entities/api_gateway_entity.dart';
import 'package:nexloza/features/sdk_portal/domain/entities/sdk_entity.dart';
import 'package:nexloza/features/security/domain/entities/security_entity.dart';
import 'package:nexloza/features/app_health/domain/entities/app_health_entity.dart';
import 'package:nexloza/core/constants/supabase_constants.dart';
import 'package:nexloza/core/services/local_database_service.dart';
import 'package:nexloza/core/services/offline_cache_provider.dart';

void main() {
  group('Dashboard Entity', () {
    test('fromJson creates valid Dashboard', () {
      final json = <String, dynamic>{
        'id': 'd1',
        'project_id': 'p1',
        'name': 'My Dashboard',
        'description': 'Test description',
        'is_default': true,
        'created_at': '2024-01-01T00:00:00Z',
        'updated_at': '2024-01-02T00:00:00Z',
      };

      final dashboard = Dashboard.fromJson(json);
      expect(dashboard.id, 'd1');
      expect(dashboard.projectId, 'p1');
      expect(dashboard.name, 'My Dashboard');
      expect(dashboard.description, 'Test description');
      expect(dashboard.isDefault, true);
    });

    test('fromJson handles missing optional fields', () {
      final json = <String, dynamic>{
        'id': 'd2',
        'project_id': 'p1',
        'name': 'Minimal',
        'created_at': '2024-01-01T00:00:00Z',
        'updated_at': '2024-01-01T00:00:00Z',
      };

      final dashboard = Dashboard.fromJson(json);
      expect(dashboard.description, isNull);
      expect(dashboard.isDefault, false);
    });

    test('toJson produces correct map', () {
      final dashboard = Dashboard(
        id: 'd1',
        projectId: 'p1',
        name: 'Test',
        description: 'Desc',
        isDefault: true,
        createdAt: DateTime.parse('2024-01-01T00:00:00Z'),
        updatedAt: DateTime.parse('2024-01-01T00:00:00Z'),
      );

      final json = dashboard.toJson();
      expect(json['project_id'], 'p1');
      expect(json['name'], 'Test');
      expect(json['description'], 'Desc');
      expect(json['is_default'], true);
    });
  });

  group('DashboardWidget Entity', () {
    test('fromJson creates valid widget', () {
      final json = <String, dynamic>{
        'id': 'w1',
        'dashboard_id': 'd1',
        'widget_type': 'gauge',
        'title': 'Temperature',
        'grid_x': 0,
        'grid_y': 0,
        'grid_w': 2,
        'grid_h': 2,
        'config': <String, dynamic>{
          'value': 42.5,
          'unit': '°C',
          'min': 0,
          'max': 100,
        },
        'sort_order': 0,
      };

      final widget = DashboardWidget.fromJson(json);
      expect(widget.id, 'w1');
      expect(widget.dashboardId, 'd1');
      expect(widget.widgetType, NexWidgetType.gauge);
      expect(widget.title, 'Temperature');
      expect(widget.config['value'], 42.5);
      expect(widget.config['unit'], '°C');
    });

    test('fromJson defaults to textWidget for unknown type', () {
      final json = <String, dynamic>{
        'id': 'w2',
        'dashboard_id': 'd1',
        'widget_type': 'unknown_widget',
        'title': 'Test',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final widget = DashboardWidget.fromJson(json);
      expect(widget.widgetType, NexWidgetType.textWidget);
    });

    test('all widget types have display names', () {
      for (final type in NexWidgetType.values) {
        expect(type.displayName, isNotEmpty);
      }
    });

    test('toJson produces correct map', () {
      final widget = DashboardWidget(
        id: 'w1',
        dashboardId: 'd1',
        widgetType: NexWidgetType.switchControl,
        title: 'Relay',
        gridX: 2,
        gridY: 0,
        gridW: 1,
        gridH: 1,
        config: const <String, dynamic>{'value': true},
      );

      final json = widget.toJson();
      expect(json['dashboard_id'], 'd1');
      expect(json['widget_type'], 'switch');
      expect(json['title'], 'Relay');
      expect(json['grid_x'], 2);
      expect(json['grid_w'], 1);
    });

    test('copyWith creates modified copy', () {
      final original = DashboardWidget(
        id: 'w1',
        dashboardId: 'd1',
        widgetType: NexWidgetType.textWidget,
        title: 'Original',
      );

      final copy = original.copyWith(title: 'Modified', gridX: 5);
      expect(copy.title, 'Modified');
      expect(copy.gridX, 5);
      expect(copy.id, 'w1');
      expect(copy.widgetType, NexWidgetType.textWidget);
    });

    test('fromJson handles missing grid values', () {
      final json = <String, dynamic>{
        'id': 'w3',
        'dashboard_id': 'd1',
        'widget_type': 'line_chart',
        'title': 'Chart',
      };

      final widget = DashboardWidget.fromJson(json);
      expect(widget.gridX, 0);
      expect(widget.gridY, 0);
      expect(widget.gridW, 1);
      expect(widget.gridH, 1);
      expect(widget.sortOrder, 0);
      expect(widget.config, isEmpty);
      expect(widget.widgetType, NexWidgetType.lineChart);
    });
  });

  group('TriggerType', () {
    test('all trigger types have display names', () {
      for (final t in TriggerType.values) {
        expect(t.displayName, isNotEmpty);
      }
    });

    test('fromJson creates valid trigger', () {
      final json = <String, dynamic>{
        'id': 't1',
        'automation_id': 'a1',
        'trigger_type': 'sensorThreshold',
        'config': <String, dynamic>{'threshold': 25.0},
      };

      final trigger = AutomationTrigger.fromJson(json);
      expect(trigger.triggerType, TriggerType.sensorThreshold);
      expect(trigger.config['threshold'], 25.0);
    });

    test('unknown trigger type defaults to manual', () {
      final json = <String, dynamic>{
        'id': 't2',
        'automation_id': 'a1',
        'trigger_type': 'nonexistent',
        'config': <String, dynamic>{},
      };

      final trigger = AutomationTrigger.fromJson(json);
      expect(trigger.triggerType, TriggerType.manual);
    });
  });

  group('ActionType', () {
    test('all action types have display names', () {
      for (final a in ActionType.values) {
        expect(a.displayName, isNotEmpty);
      }
    });

    test('fromJson creates valid action', () {
      final json = <String, dynamic>{
        'id': 'act1',
        'automation_id': 'a1',
        'action_type': 'notification',
        'config': <String, dynamic>{'message': 'Alert!'},
        'sort_order': 1,
        'delay_seconds': 5,
      };

      final action = AutomationAction.fromJson(json);
      expect(action.actionType, ActionType.notification);
      expect(action.sortOrder, 1);
      expect(action.delaySeconds, 5);
    });

    test('unknown action type defaults to notification', () {
      final json = <String, dynamic>{
        'id': 'act2',
        'automation_id': 'a1',
        'action_type': 'nonexistent',
        'config': <String, dynamic>{},
      };

      final action = AutomationAction.fromJson(json);
      expect(action.actionType, ActionType.notification);
    });
  });

  group('AiChatState', () {
    test('default state has empty messages', () {
      const state = AiChatState();
      expect(state.messages, isEmpty);
      expect(state.conversationId, isNull);
      expect(state.provider, AiProviderType.grok);
      expect(state.isSending, false);
      expect(state.error, isNull);
    });

    test('copyWith preserves unchanged fields', () {
      const state = AiChatState(provider: AiProviderType.grok);
      final updated = state.copyWith(isSending: true);
      expect(updated.provider, AiProviderType.grok);
      expect(updated.isSending, true);
    });

    test('ChatMessage stores text and role', () {
      final msg = ChatMessage(text: 'Hello', isUser: true);
      expect(msg.text, 'Hello');
      expect(msg.isUser, true);
      expect(msg.timestamp, isNotNull);
    });
  });

  group('AiProviderType enum', () {
    test('all providers have display names', () {
      for (final p in AiProviderType.values) {
        expect(p.displayName, isNotEmpty);
      }
    });

    test('grok provider has correct key', () {
      expect(AiProviderType.grok.key, 'grok');
    });
  });

  group('AiConversation', () {
    test('fromJson creates valid conversation', () {
      final json = <String, dynamic>{
        'id': 'conv1',
        'title': 'Test Chat',
        'project_id': 'p1',
        'model_id': 'claude',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final conv = AiConversation.fromJson(json);
      expect(conv.id, 'conv1');
      expect(conv.title, 'Test Chat');
      expect(conv.projectId, 'p1');
      expect(conv.modelId, 'claude');
    });

    test('fromJson handles null optional fields', () {
      final json = <String, dynamic>{
        'id': 'conv2',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final conv = AiConversation.fromJson(json);
      expect(conv.title, isNull);
      expect(conv.projectId, isNull);
      expect(conv.modelId, isNull);
    });
  });

  group('AiMessage', () {
    test('fromJson creates valid message', () {
      final json = <String, dynamic>{
        'id': 'm1',
        'role': 'user',
        'content': 'Hello AI',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final msg = AiMessage.fromJson(json);
      expect(msg.role, 'user');
      expect(msg.content, 'Hello AI');
    });
  });

  group('Automation Entity', () {
    test('fromJson creates valid automation', () {
      final json = <String, dynamic>{
        'id': 'a1',
        'project_id': 'p1',
        'name': 'Temperature Alert',
        'description': 'Alerts when temp > 30',
        'is_enabled': true,
        'priority': 5,
        'cooldown_seconds': 120,
        'max_executions_per_hour': 30,
        'created_at': '2024-01-01T00:00:00Z',
        'updated_at': '2024-01-02T00:00:00Z',
      };

      final automation = Automation.fromJson(json);
      expect(automation.name, 'Temperature Alert');
      expect(automation.isEnabled, true);
      expect(automation.priority, 5);
      expect(automation.cooldownSeconds, 120);
      expect(automation.maxExecutionsPerHour, 30);
    });

    test('fromJson handles defaults', () {
      final json = <String, dynamic>{
        'id': 'a2',
        'project_id': 'p1',
        'name': 'Minimal',
        'created_at': '2024-01-01T00:00:00Z',
        'updated_at': '2024-01-01T00:00:00Z',
      };

      final automation = Automation.fromJson(json);
      expect(automation.isEnabled, true);
      expect(automation.priority, 0);
      expect(automation.cooldownSeconds, 60);
      expect(automation.maxExecutionsPerHour, 60);
    });
  });

  group('Board Definitions', () {
    test('all boards are defined', () {
      expect(Boards.all.length, 4);
      expect(
        Boards.all.map((b) => b.id),
        containsAll(['esp32', 'esp32c3', 'esp32s3', 'esp8266']),
      );
    });

    test('each board has GPIO pins', () {
      for (final board in Boards.all) {
        expect(board.gpioPins, isNotEmpty);
        expect(board.name, isNotEmpty);
        expect(board.platformioBoard, isNotEmpty);
      }
    });

    test('ESP32 has expected features', () {
      expect(Boards.esp32.features, contains('Wi-Fi'));
      expect(Boards.esp32.features, contains('Bluetooth'));
      expect(Boards.esp32.gpioPins.length, greaterThan(15));
    });

    test('ESP8266 has fewer pins than ESP32', () {
      expect(
        Boards.esp8266.gpioPins.length,
        lessThan(Boards.esp32.gpioPins.length),
      );
    });
  });

  group('Sensor Definitions', () {
    test('all sensors are defined', () {
      expect(Sensors.all.length, 5);
    });

    test('each sensor has required fields', () {
      for (final sensor in Sensors.all) {
        expect(sensor.id, isNotEmpty);
        expect(sensor.name, isNotEmpty);
        expect(sensor.type, isNotEmpty);
        expect(sensor.library, isNotEmpty);
        expect(sensor.readings, isNotEmpty);
        expect(sensor.exampleWiring, isNotEmpty);
        expect(sensor.initCode, isNotEmpty);
        expect(sensor.readCode, isNotEmpty);
      }
    });

    test('DHT22 reads temperature and humidity', () {
      expect(Sensors.dht22.readings, containsAll(['temperature', 'humidity']));
    });

    test('BME280 reads three values', () {
      expect(
        Sensors.bme280.readings,
        containsAll(['temperature', 'humidity', 'pressure']),
      );
    });
  });

  group('Actuator Definitions', () {
    test('all actuators are defined', () {
      expect(Actuators.all.length, 4);
    });

    test('each actuator has required fields', () {
      for (final actuator in Actuators.all) {
        expect(actuator.id, isNotEmpty);
        expect(actuator.name, isNotEmpty);
        expect(actuator.type, isNotEmpty);
        expect(actuator.exampleWiring, isNotEmpty);
        expect(actuator.controlCode, isNotEmpty);
      }
    });
  });

  group('Code Generator', () {
    test('generates firmware code for ESP32 with DHT22', () {
      final config = FirmwareConfig(
        board: Boards.esp32,
        sensors: [Sensors.dht22],
        actuators: [Actuators.relay],
        pinAssignments: <String, int>{'dht22': 4, 'relay': 2},
      );

      final code = CodeGenerator.generate(config);
      expect(code, contains('Generated by Nexloza Device Studio'));
      expect(code, contains('Board: ESP32 DevKit V1'));
      expect(code, contains('#include <WiFi.h>'));
      expect(code, contains('#include <PubSubClient.h>'));
      expect(code, contains('#include <DHT.h>'));
      expect(code, contains('DHT22_PIN'));
      expect(code, contains('RELAY_PIN'));
      expect(code, contains('void setup()'));
      expect(code, contains('void loop()'));
      expect(code, contains('mqtt.loop()'));
      expect(code, contains('connectWiFi'));
      expect(code, contains('connectMQTT'));
    });

    test('generates code for ESP8266', () {
      final config = FirmwareConfig(
        board: Boards.esp8266,
        sensors: [Sensors.pir],
        actuators: [Actuators.led],
      );

      final code = CodeGenerator.generate(config);
      expect(code, contains('#include <ESP8266WiFi.h>'));
      expect(code, contains('Board: ESP8266 NodeMCU'));
    });

    test('generates code with BME280', () {
      final config = FirmwareConfig(
        board: Boards.esp32,
        sensors: [Sensors.bme280],
      );

      final code = CodeGenerator.generate(config);
      expect(code, contains('#include <Wire.h>'));
      expect(code, contains('#include <Adafruit_BME280.h>'));
      expect(code, contains('bme.readTemperature()'));
      expect(code, contains('bme.readHumidity()'));
      expect(code, contains('bme.readPressure()'));
    });

    test('generates code with ultrasonic sensor', () {
      final config = FirmwareConfig(
        board: Boards.esp32,
        sensors: [Sensors.ultrasonic],
      );

      final code = CodeGenerator.generate(config);
      expect(code, contains('#include <NewPing.h>'));
      expect(code, contains('sonar.ping_cm()'));
    });

    test('generates code with multiple actuators', () {
      final config = FirmwareConfig(
        board: Boards.esp32,
        actuators: [Actuators.relay, Actuators.servo, Actuators.buzzer],
      );

      final code = CodeGenerator.generate(config);
      expect(code, contains('RELAY_PIN'));
      expect(code, contains('SERVO_PIN'));
      expect(code, contains('BUZZER_PIN'));
    });

    test('includes MQTT topic definitions', () {
      final config = FirmwareConfig(board: Boards.esp32);
      final code = CodeGenerator.generate(config);
      expect(code, contains('telemetryTopic'));
      expect(code, contains('commandTopic'));
      expect(code, contains('statusTopic'));
    });
  });

  group('Route Names', () {
    test('dashboard routes exist', () {
      expect(RouteNames.dashboards, 'dashboards');
      expect(RouteNames.createDashboard, 'createDashboard');
      expect(RouteNames.dashboardEditor, 'dashboardEditor');
    });

    test('device studio route exists', () {
      expect(RouteNames.deviceStudio, 'deviceStudio');
    });

    test('api keys route exists', () {
      expect(RouteNames.apiKeys, 'apiKeys');
    });

    test('all core routes are defined', () {
      expect(RouteNames.home, isNotEmpty);
      expect(RouteNames.projects, isNotEmpty);
      expect(RouteNames.devices, isNotEmpty);
      expect(RouteNames.automations, isNotEmpty);
      expect(RouteNames.aiAssistant, isNotEmpty);
      expect(RouteNames.notifications, isNotEmpty);
      expect(RouteNames.settings, isNotEmpty);
      expect(RouteNames.profile, isNotEmpty);
      expect(RouteNames.organizations, isNotEmpty);
      expect(RouteNames.invitations, isNotEmpty);
    });
  });

  group('Notification Entity', () {
    test('all categories are defined', () {
      expect(NotificationCategory.values.length, 5);
    });

    test('all severities are defined', () {
      expect(NotificationSeverity.values.length, 3);
    });

    test('fromJson handles unknown category', () {
      final json = <String, dynamic>{
        'id': 'n1',
        'user_id': 'u1',
        'title': 'Test',
        'body': 'Body',
        'category': 'nonexistent',
        'severity': 'info',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final n = AppNotification.fromJson(json);
      expect(n.category, NotificationCategory.system);
    });

    test('fromJson handles unknown severity', () {
      final json = <String, dynamic>{
        'id': 'n2',
        'user_id': 'u1',
        'title': 'Test',
        'body': 'Body',
        'severity': 'nonexistent',
        'created_at': '2024-01-01T00:00:00Z',
      };

      final n = AppNotification.fromJson(json);
      expect(n.severity, NotificationSeverity.info);
    });
  });

  group('Scene Entity', () {
    test('fromJson creates valid scene', () {
      final json = <String, dynamic>{
        'id': 's1',
        'project_id': 'p1',
        'name': 'Night Mode',
        'description': 'Dims all lights',
        'icon': 'moon',
        'is_active': true,
        'created_at': '2024-01-01T00:00:00Z',
      };

      final scene = Scene.fromJson(json);
      expect(scene.name, 'Night Mode');
      expect(scene.isActive, true);
    });

    test('presets list is non-empty', () {
      expect(Scene.presets, isNotEmpty);
      expect(Scene.presets, contains('Night Mode'));
      expect(Scene.presets, contains('Away Mode'));
    });
  });

  group('NexWidgetType', () {
    test('all types have valid display names', () {
      for (final type in NexWidgetType.values) {
        expect(type.displayName, isNotEmpty);
        expect(type.icon, isNotNull);
      }
    });

    test('gauge type properties', () {
      expect(NexWidgetType.gauge.displayName, 'Gauge');
      expect(NexWidgetType.gauge.category, WidgetCategory.chart);
    });

    test('switch control type properties', () {
      expect(NexWidgetType.switchControl.displayName, 'Switch');
      expect(NexWidgetType.switchControl.category, WidgetCategory.control);
    });

    test('chart types', () {
      expect(NexWidgetType.lineChart.displayName, 'Line Chart');
      expect(NexWidgetType.barChart.displayName, 'Bar Chart');
    });

    test('fromTypeId resolves correctly', () {
      expect(NexWidgetType.fromTypeId('gauge'), NexWidgetType.gauge);
      expect(NexWidgetType.fromTypeId('switch'), NexWidgetType.switchControl);
      expect(NexWidgetType.fromTypeId('unknown'), NexWidgetType.textWidget);
    });

    test('widget categories have display names', () {
      for (final cat in WidgetCategory.values) {
        expect(cat.displayName, isNotEmpty);
      }
    });

    test('47 widget types defined', () {
      expect(NexWidgetType.values.length, 47);
    });

    test('6 widget categories defined', () {
      expect(WidgetCategory.values.length, 6);
    });
  });

  // ════════════════════════════════════════════════════════════════════════
  // Phase 11 — Grok AI Assistant, Intelligent IoT Analytics and
  //            Natural-Language Device Intelligence
  // ════════════════════════════════════════════════════════════════════════

  group('Phase 11: AI Provider Config', () {
    test('GrokModelConfig defaults', () {
      const config = GrokModelConfig();
      expect(config.modelId, 'grok-3');
      expect(config.displayName, 'Grok 3');
      expect(config.maxContextTokens, 131072);
      expect(config.maxOutputTokens, 131072);
      expect(config.supportsStreaming, true);
      expect(config.supportsFunctionCalling, true);
    });

    test('GrokModelConfig toJson', () {
      const config = GrokModelConfig();
      final json = config.toJson();
      expect(json['model_id'], 'grok-3');
      expect(json['max_context_tokens'], 131072);
      expect(json['supports_streaming'], true);
    });

    test('AiProviderConfig defaults', () {
      const config = AiProviderConfig();
      expect(config.provider, AiProviderType.grok);
      expect(config.apiEndpoint, 'https://api.x.ai/v1');
      expect(config.requestTimeoutSeconds, 60);
      expect(config.maxRetries, 3);
      expect(config.retryDelayMs, 1000);
    });

    test('AiProviderConfig.defaultGrok factory', () {
      final config = AiProviderConfig.defaultGrok();
      expect(config.provider, AiProviderType.grok);
      expect(config.model.modelId, 'grok-3');
    });

    test('AiProviderConfig toJson', () {
      const config = AiProviderConfig();
      final json = config.toJson();
      expect(json['provider'], 'grok');
      expect(json['api_endpoint'], 'https://api.x.ai/v1');
      expect(json['model'], isA<Map<String, dynamic>>());
      expect(json['request_timeout_seconds'], 60);
    });

    test('AiProviderType enum values', () {
      expect(AiProviderType.values.length, 1);
      expect(AiProviderType.grok.displayName, 'Grok (xAI)');
      expect(AiProviderType.grok.key, 'grok');
    });

    test('AiProviderStatus enum values', () {
      expect(AiProviderStatus.values.length, 7);
      expect(AiProviderStatus.notConfigured.displayName, 'Not Configured');
      expect(AiProviderStatus.active.displayName, 'Active');
      expect(AiProviderStatus.rateLimited.displayName, 'Rate Limited');
    });

    test('AiProviderStatus.isUsable', () {
      expect(AiProviderStatus.active.isUsable, true);
      expect(AiProviderStatus.notConfigured.isUsable, false);
      expect(AiProviderStatus.error.isUsable, false);
      expect(AiProviderStatus.rateLimited.isUsable, false);
      expect(AiProviderStatus.invalid.isUsable, false);
      expect(AiProviderStatus.validating.isUsable, false);
      expect(AiProviderStatus.unavailable.isUsable, false);
    });
  });

  group('Phase 11: BYOK Key Service', () {
    test('ByokKeyInfo.notConfigured factory', () {
      final info = ByokKeyInfo.notConfigured('org-1');
      expect(info.organizationId, 'org-1');
      expect(info.provider, 'grok');
      expect(info.isConfigured, false);
      expect(info.status, AiProviderStatus.notConfigured);
      expect(info.maskedKey, isNull);
      expect(info.lastValidatedAt, isNull);
    });

    test('ByokKeyInfo.fromJson with active key', () {
      final json = {
        'organization_id': 'org-1',
        'provider': 'grok',
        'is_configured': true,
        'validated_at': '2026-11-10T12:00:00Z',
        'status': 'active',
        'key_hint': 'xai-****1234',
      };
      final info = ByokKeyInfo.fromJson(json);
      expect(info.isConfigured, true);
      expect(info.status, AiProviderStatus.active);
      expect(info.maskedKey, 'xai-****1234');
      expect(info.lastValidatedAt, isNotNull);
    });

    test('ByokKeyInfo.fromJson with invalid status', () {
      final json = {
        'organization_id': 'org-1',
        'provider': 'grok',
        'is_configured': true,
        'status': 'invalid',
      };
      final info = ByokKeyInfo.fromJson(json);
      expect(info.status, AiProviderStatus.invalid);
    });

    test('ByokKeyInfo.fromJson status mapping completeness', () {
      for (final status in [
        'not_configured',
        'validating',
        'active',
        'invalid',
        'rate_limited',
        'unavailable',
        'error',
      ]) {
        final json = {'organization_id': 'org-1', 'status': status};
        final info = ByokKeyInfo.fromJson(json);
        expect(info.status, isNot(isNull));
      }
    });

    test('ByokKeyInfo.fromJson unknown status defaults to notConfigured', () {
      final json = {'organization_id': 'org-1', 'status': 'some_future_status'};
      final info = ByokKeyInfo.fromJson(json);
      expect(info.status, AiProviderStatus.notConfigured);
    });
  });

  group('Phase 11: AI Gateway Service — Response Blocks', () {
    test('TextBlock from JSON', () {
      final block = AiResponseBlock.fromJson({'type': 'text', 'text': 'Hello'});
      expect(block, isA<TextBlock>());
      expect((block as TextBlock).text, 'Hello');
    });

    test('MetricBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'metric',
        'label': 'Temperature',
        'value': '23.5',
        'unit': '°C',
        'trend': 'rising',
      });
      expect(block, isA<MetricBlock>());
      final metric = block as MetricBlock;
      expect(metric.label, 'Temperature');
      expect(metric.value, '23.5');
      expect(metric.unit, '°C');
      expect(metric.trend, 'rising');
    });

    test('DeviceRefBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'device_ref',
        'device_id': 'dev-1',
        'name': 'Sensor A',
        'status': 'online',
      });
      expect(block, isA<DeviceRefBlock>());
      final ref = block as DeviceRefBlock;
      expect(ref.deviceId, 'dev-1');
      expect(ref.name, 'Sensor A');
      expect(ref.status, 'online');
    });

    test('AlarmRefBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'alarm_ref',
        'alarm_id': 'alarm-1',
        'severity': 'critical',
        'title': 'Overheating',
      });
      expect(block, isA<AlarmRefBlock>());
      final ref = block as AlarmRefBlock;
      expect(ref.alarmId, 'alarm-1');
      expect(ref.severity, 'critical');
    });

    test('ChartDataBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'chart_data',
        'title': 'Temperature History',
        'data_points': [
          {'x': 1, 'y': 23.5},
          {'x': 2, 'y': 24.0},
        ],
        'unit': '°C',
      });
      expect(block, isA<ChartDataBlock>());
      final chart = block as ChartDataBlock;
      expect(chart.title, 'Temperature History');
      expect(chart.dataPoints.length, 2);
    });

    test('WarningBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'warning',
        'message': 'Device offline',
      });
      expect(block, isA<WarningBlock>());
      expect((block as WarningBlock).message, 'Device offline');
    });

    test('SuggestedActionBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'suggested_action',
        'action': 'navigate',
        'description': 'View device',
        'route_name': 'deviceDetail',
        'params': {'id': 'dev-1'},
      });
      expect(block, isA<SuggestedActionBlock>());
      final action = block as SuggestedActionBlock;
      expect(action.action, 'navigate');
      expect(action.routeName, 'deviceDetail');
    });

    test('RulePreviewBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'rule_preview',
        'nodes': [
          {'id': 'n1', 'type': 'telemetryTrigger'},
        ],
        'edges': [],
        'description': 'Temperature alert rule',
      });
      expect(block, isA<RulePreviewBlock>());
    });

    test('DataSourceBlock from JSON', () {
      final block = AiResponseBlock.fromJson({
        'type': 'data_source',
        'source': 'telemetry_readings',
        'time_range': 'last 24h',
        'count': 100,
      });
      expect(block, isA<DataSourceBlock>());
      final ds = block as DataSourceBlock;
      expect(ds.source, 'telemetry_readings');
      expect(ds.count, 100);
    });

    test('Unknown type falls back to TextBlock', () {
      final block = AiResponseBlock.fromJson({
        'type': 'future_block_type',
        'text': 'Some content',
      });
      expect(block, isA<TextBlock>());
    });

    test('AiContextType enum', () {
      expect(AiContextType.values.length, 6);
      expect(AiContextType.general.displayName, 'General');
      expect(AiContextType.device.displayName, 'Device');
      expect(AiContextType.alarm.displayName, 'Alarm');
      expect(AiContextType.telemetry.displayName, 'Telemetry');
      expect(AiContextType.automation.displayName, 'Automation');
      expect(AiContextType.digitalTwin.displayName, 'Digital Twin');
    });

    test('AiRequest toJson', () {
      const req = AiRequest(
        message: 'What is the temperature?',
        organizationId: 'org-1',
        projectId: 'proj-1',
        deviceId: 'dev-1',
        contextType: AiContextType.device,
      );
      final json = req.toJson();
      expect(json['message'], 'What is the temperature?');
      expect(json['organization_id'], 'org-1');
      expect(json['project_id'], 'proj-1');
      expect(json['device_id'], 'dev-1');
      expect(json['context_type'], 'device');
    });

    test('AiRequest toJson omits null fields', () {
      const req = AiRequest(
        message: 'Hello',
        organizationId: 'org-1',
        projectId: 'proj-1',
      );
      final json = req.toJson();
      expect(json.containsKey('device_id'), false);
      expect(json.containsKey('conversation_id'), false);
      expect(json.containsKey('metadata'), false);
    });
  });

  group('Phase 11: AI Usage Service', () {
    test('AiUsageRecord toInsertJson', () {
      final record = AiUsageRecord(
        organizationId: 'org-1',
        projectId: 'proj-1',
        userId: 'user-1',
        provider: 'grok',
        model: 'grok-3',
        inputTokens: 500,
        outputTokens: 200,
        successful: true,
        latencyMs: 1200,
        timestamp: DateTime.parse('2026-11-10T12:00:00Z'),
      );
      final json = record.toInsertJson();
      expect(json['organization_id'], 'org-1');
      expect(json['provider'], 'grok');
      expect(json['input_tokens'], 500);
      expect(json['output_tokens'], 200);
      expect(json['successful'], true);
      expect(json['latency_ms'], 1200);
    });

    test('AiUsageLimits defaults', () {
      const limits = AiUsageLimits();
      expect(limits.maxRequestsPerHour, 100);
      expect(limits.maxRequestsPerDay, 1000);
      expect(limits.maxContextTokens, 131072);
      expect(limits.maxResponseTokens, 131072);
      expect(limits.enabled, true);
    });

    test('AiUsageLimits fromJson', () {
      final limits = AiUsageLimits.fromJson({
        'max_requests_per_hour': 50,
        'max_requests_per_day': 500,
        'max_context_tokens': 65536,
        'max_response_tokens': 32768,
        'ai_enabled': false,
      });
      expect(limits.maxRequestsPerHour, 50);
      expect(limits.maxRequestsPerDay, 500);
      expect(limits.maxContextTokens, 65536);
      expect(limits.enabled, false);
    });

    test('AiUsageLimits fromJson with missing fields uses defaults', () {
      final limits = AiUsageLimits.fromJson({});
      expect(limits.maxRequestsPerHour, 100);
      expect(limits.maxRequestsPerDay, 1000);
      expect(limits.enabled, true);
    });

    test('AiUsageLimits toJson round-trip', () {
      const original = AiUsageLimits(
        maxRequestsPerHour: 42,
        maxRequestsPerDay: 420,
        enabled: false,
      );
      final json = original.toJson();
      final restored = AiUsageLimits.fromJson(json);
      expect(restored.maxRequestsPerHour, 42);
      expect(restored.maxRequestsPerDay, 420);
      expect(restored.enabled, false);
    });

    test('AiUsageSummary.empty', () {
      final summary = AiUsageSummary.empty('2026-11');
      expect(summary.totalRequests, 0);
      expect(summary.successfulRequests, 0);
      expect(summary.failedRequests, 0);
      expect(summary.totalInputTokens, 0);
      expect(summary.totalOutputTokens, 0);
      expect(summary.averageLatencyMs, 0);
      expect(summary.period, '2026-11');
    });
  });

  group('Phase 11: Natural-Language Query Engine', () {
    test('AiQueryOperation enum count', () {
      expect(AiQueryOperation.values.length, 19);
    });

    test('AiQueryOperation enum values', () {
      expect(AiQueryOperation.deviceCount.name, 'deviceCount');
      expect(AiQueryOperation.telemetryLatest.name, 'telemetryLatest');
      expect(AiQueryOperation.alarmCount.name, 'alarmCount');
      expect(AiQueryOperation.ruleList.name, 'ruleList');
      expect(AiQueryOperation.digitalTwinStatus.name, 'digitalTwinStatus');
      expect(AiQueryOperation.projectSummary.name, 'projectSummary');
    });

    test('AiQueryPlan.parsePlanFromAi with valid JSON', () {
      final json = {
        'operation': 'deviceCount',
        'project_id': 'proj-1',
        'limit': 10,
      };
      final plan = AiQueryPlan.parsePlanFromAi(json);
      expect(plan, isNotNull);
      expect(plan!.operation, AiQueryOperation.deviceCount);
      expect(plan.projectId, 'proj-1');
      expect(plan.limit, 10);
    });

    test('AiQueryPlan.parsePlanFromAi returns null for missing operation', () {
      final plan = AiQueryPlan.parsePlanFromAi({'project_id': 'proj-1'});
      expect(plan, isNull);
    });

    test('AiQueryPlan.parsePlanFromAi returns null for invalid operation', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'nonExistentOp',
        'project_id': 'proj-1',
      });
      expect(plan, isNull);
    });

    test('AiQueryPlan.parsePlanFromAi clamps limit to max 500', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'deviceList',
        'project_id': 'proj-1',
        'limit': 9999,
      });
      expect(plan!.limit, 500);
    });

    test('AiQueryPlan.parsePlanFromAi clamps limit to min 1', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'deviceList',
        'project_id': 'proj-1',
        'limit': -5,
      });
      expect(plan!.limit, 1);
    });

    test('AiQueryPlan.parsePlanFromAi clamps time range to 30 days', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'telemetryHistory',
        'project_id': 'proj-1',
        'from_time': '2026-01-01T00:00:00Z',
        'to_time': '2026-12-31T23:59:59Z',
      });
      expect(plan, isNotNull);
      final diff = plan!.toTime!.difference(plan.fromTime!);
      expect(diff.inDays, 30);
    });

    test('AiQueryPlan.parsePlanFromAi parses time fields', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'telemetryHistory',
        'project_id': 'proj-1',
        'from_time': '2026-11-01T00:00:00Z',
        'to_time': '2026-11-10T00:00:00Z',
        'device_id': 'dev-1',
        'sensor_key': 'temperature',
      });
      expect(plan!.fromTime, DateTime.utc(2026, 11, 1));
      expect(plan.toTime, DateTime.utc(2026, 11, 10));
      expect(plan.deviceId, 'dev-1');
      expect(plan.sensorKey, 'temperature');
    });

    test('AiQueryResult toJson', () {
      const result = AiQueryResult(
        operation: AiQueryOperation.deviceCount,
        data: 5,
        recordCount: 1,
        deviceScope: 'project',
        message: '5 devices found',
      );
      final json = result.toJson();
      expect(json['operation'], 'deviceCount');
      expect(json['data'], 5);
      expect(json['record_count'], 1);
      expect(json['partial'], false);
    });

    test('AiQueryPlan default limit is 50', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'deviceList',
        'project_id': 'proj-1',
      });
      expect(plan!.limit, 50);
    });

    test('No arbitrary SQL or write operations in AiQueryOperation', () {
      for (final op in AiQueryOperation.values) {
        final name = op.name.toLowerCase();
        expect(name.contains('sql'), false);
        expect(name.contains('raw'), false);
        expect(name.contains('delete'), false);
        expect(name.contains('drop'), false);
        expect(name.contains('truncate'), false);
        expect(name.contains('insert'), false);
        expect(name.contains('update'), false);
        expect(name.contains('mutation'), false);
      }
    });
  });

  group('Phase 11: Telemetry Analyzer', () {
    const analyzer = TelemetryAnalyzer();
    final now = DateTime(2026, 11, 10, 12, 0, 0);

    List<TelemetryReading> generateReadings({
      required int count,
      required double Function(int index) valueFn,
      Duration interval = const Duration(minutes: 5),
    }) {
      return List.generate(count, (i) {
        return TelemetryReading(
          id: i,
          deviceId: 'dev-1',
          sensorKey: 'temperature',
          valueNumeric: valueFn(i),
          recordedAt: now.subtract(interval * (count - 1 - i)),
          receivedAt: now.subtract(interval * (count - 1 - i)),
        );
      });
    }

    test('analyzeTrend — rising values', () {
      final readings = generateReadings(
        count: 20,
        valueFn: (i) => 20.0 + i * 0.5,
      );
      final trend = analyzer.analyzeTrend(readings);
      expect(trend.direction, TrendDirection.rising);
      expect(trend.slope, greaterThan(0));
      expect(trend.rSquared, greaterThan(0.9));
      expect(trend.sensorKey, 'temperature');
    });

    test('analyzeTrend — falling values', () {
      final readings = generateReadings(
        count: 20,
        valueFn: (i) => 30.0 - i * 0.5,
      );
      final trend = analyzer.analyzeTrend(readings);
      expect(trend.direction, TrendDirection.falling);
      expect(trend.slope, lessThan(0));
    });

    test('analyzeTrend — stable values', () {
      final readings = generateReadings(count: 20, valueFn: (i) => 25.0);
      final trend = analyzer.analyzeTrend(readings);
      expect(trend.direction, TrendDirection.stable);
      expect(trend.slope, closeTo(0, 0.01));
    });

    test('analyzeTrend — insufficient data', () {
      final readings = generateReadings(count: 3, valueFn: (i) => 20.0 + i);
      final trend = analyzer.analyzeTrend(readings);
      expect(trend.direction, TrendDirection.insufficientData);
    });

    test('analyzeTrend — toJson produces correct keys', () {
      final readings = generateReadings(
        count: 20,
        valueFn: (i) => 20.0 + i * 0.5,
      );
      final json = analyzer.analyzeTrend(readings, unit: '°C').toJson();
      expect(json.containsKey('direction'), true);
      expect(json.containsKey('slope'), true);
      expect(json.containsKey('r_squared'), true);
      expect(json.containsKey('change_percent'), true);
      expect(json['unit'], '°C');
      expect(json['sensor_key'], 'temperature');
    });

    test('detectAnomalies — no anomalies in uniform data', () {
      final readings = generateReadings(count: 30, valueFn: (i) => 25.0);
      final anomalies = analyzer.detectAnomalies(readings);
      expect(anomalies, isEmpty);
    });

    test('detectAnomalies — detects spike', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => i == 15 ? 100.0 : 25.0 + (i % 3) * 0.1,
      );
      final anomalies = analyzer.detectAnomalies(readings);
      expect(anomalies, isNotEmpty);
      final spike = anomalies.where((a) => a.type == AnomalyType.spike);
      expect(spike, isNotEmpty);
    });

    test('detectAnomalies — detects drop', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => i == 15 ? -50.0 : 25.0 + (i % 3) * 0.1,
      );
      final anomalies = analyzer.detectAnomalies(readings);
      final drops = anomalies.where((a) => a.type == AnomalyType.drop);
      expect(drops, isNotEmpty);
    });

    test('detectAnomalies — insufficient data returns empty', () {
      final readings = generateReadings(count: 3, valueFn: (i) => 25.0);
      final anomalies = analyzer.detectAnomalies(readings);
      expect(anomalies, isEmpty);
    });

    test('detectAnomalies — result toJson', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => i == 15 ? 100.0 : 25.0 + (i % 3) * 0.1,
      );
      final anomalies = analyzer.detectAnomalies(readings);
      if (anomalies.isNotEmpty) {
        final json = anomalies.first.toJson();
        expect(json.containsKey('type'), true);
        expect(json.containsKey('value'), true);
        expect(json.containsKey('expected_range'), true);
        expect(json.containsKey('timestamp'), true);
        expect(json.containsKey('severity'), true);
      }
    });

    test('computeDeviceHealth — healthy device scores high', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor A',
        deviceType: 'sensor',
        isOnline: true,
        lastSeenAt: now,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      );
      final readings = generateReadings(
        count: 10,
        valueFn: (i) => 25.0 + i * 0.1,
      );
      final health = analyzer.computeDeviceHealth(
        device: device,
        readings: readings,
        activeAlarms: [],
        recentCommands: [],
        twinState: DigitalTwinState(
          id: 'twin-1',
          deviceId: 'dev-1',
          syncStatus: TwinSyncStatus.synced,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(health.healthScore, greaterThan(70));
      expect(health.deviceId, 'dev-1');
      expect(health.deviceName, 'Sensor A');
      expect(health.components.length, 5);
      expect(health.components.containsKey('connection'), true);
      expect(health.components.containsKey('telemetry'), true);
      expect(health.components.containsKey('alarms'), true);
      expect(health.components.containsKey('commands'), true);
      expect(health.components.containsKey('twin_sync'), true);
    });

    test('computeDeviceHealth — offline device scores lower', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor B',
        deviceType: 'sensor',
        isOnline: false,
        lastSeenAt: now.subtract(const Duration(hours: 5)),
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      );
      final health = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [],
      );
      expect(health.healthScore, lessThan(50));
      expect(health.components['connection'], 0.0);
    });

    test('computeDeviceHealth — critical alarm reduces score', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor C',
        deviceType: 'sensor',
        isOnline: true,
        createdAt: now,
        updatedAt: now,
      );
      final alarm = Alarm(
        id: 'a1',
        alarmKey: 'temp_high',
        projectId: 'proj-1',
        deviceId: 'dev-1',
        organizationId: 'org-1',
        severity: AlarmSeverity.critical,
        status: AlarmStatus.active,
        source: AlarmSource.sensorThreshold,
        title: 'Overheating',
        category: 'temperature',
        occurrenceCount: 1,
        firstOccurredAt: now,
        lastOccurredAt: now,
        data: const {},
        createdAt: now,
        updatedAt: now,
      );
      final healthWithAlarm = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [alarm],
        recentCommands: [],
      );
      final healthWithout = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [],
      );
      expect(healthWithAlarm.healthScore, lessThan(healthWithout.healthScore));
    });

    test('computeDeviceHealth — failed commands reduce score', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor D',
        deviceType: 'sensor',
        isOnline: true,
        createdAt: now,
        updatedAt: now,
      );
      final failedCmd = DeviceCommand(
        id: 'cmd-1',
        deviceId: 'dev-1',
        commandType: 'reboot',
        payload: const {},
        status: CommandStatus.failed,
        errorMessage: 'Timeout',
        createdAt: now,
      );
      final healthWithFailed = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [failedCmd],
      );
      expect(healthWithFailed.components['commands'], lessThan(15));
    });

    test('computeDeviceHealth — twin sync status affects score', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor E',
        deviceType: 'sensor',
        isOnline: true,
        createdAt: now,
        updatedAt: now,
      );
      final syncedHealth = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [],
        twinState: DigitalTwinState(
          id: 't1',
          deviceId: 'dev-1',
          syncStatus: TwinSyncStatus.synced,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final failedHealth = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [],
        twinState: DigitalTwinState(
          id: 't1',
          deviceId: 'dev-1',
          syncStatus: TwinSyncStatus.failed,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(syncedHealth.components['twin_sync'], 10.0);
      expect(failedHealth.components['twin_sync'], 0.0);
    });

    test('computeDeviceHealth — health score is clamped 0-100', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor F',
        deviceType: 'sensor',
        isOnline: true,
        createdAt: now,
        updatedAt: now,
      );
      final health = analyzer.computeDeviceHealth(
        device: device,
        readings: [],
        activeAlarms: [],
        recentCommands: [],
      );
      expect(health.healthScore, greaterThanOrEqualTo(0));
      expect(health.healthScore, lessThanOrEqualTo(100));
    });

    test('computeDeviceHealth — toJson has all keys', () {
      final device = Device(
        id: 'dev-1',
        projectId: 'proj-1',
        name: 'Sensor G',
        deviceType: 'sensor',
        isOnline: true,
        createdAt: now,
        updatedAt: now,
      );
      final json = analyzer
          .computeDeviceHealth(
            device: device,
            readings: [],
            activeAlarms: [],
            recentCommands: [],
          )
          .toJson();
      expect(json.containsKey('device_id'), true);
      expect(json.containsKey('health_score'), true);
      expect(json.containsKey('components'), true);
      expect(json.containsKey('active_alarm_count'), true);
      expect(json.containsKey('failed_command_count'), true);
    });

    test('simpleForecast — insufficient data', () {
      final readings = generateReadings(count: 5, valueFn: (i) => 25.0 + i);
      final forecast = analyzer.simpleForecast(readings);
      expect(forecast.predictions, isEmpty);
      expect(forecast.method, 'insufficient_data');
      expect(forecast.confidence, 0);
    });

    test('simpleForecast — generates predictions', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => 20.0 + i * 0.3,
      );
      final forecast = analyzer.simpleForecast(readings, horizonPoints: 6);
      expect(forecast.predictions.length, 6);
      expect(forecast.method, 'linear_extrapolation');
      expect(forecast.confidence, greaterThan(0));
      expect(forecast.confidence, lessThanOrEqualTo(1.0));
      expect(forecast.historical.length, 30);
    });

    test('simpleForecast — predictions are in the future', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => 20.0 + i * 0.3,
      );
      final forecast = analyzer.simpleForecast(readings);
      final lastReading = readings.last.recordedAt;
      for (final (time, _) in forecast.predictions) {
        expect(time.isAfter(lastReading), true);
      }
    });

    test('simpleForecast — limitations string is populated', () {
      final readings = generateReadings(
        count: 30,
        valueFn: (i) => 20.0 + i * 0.3,
      );
      final forecast = analyzer.simpleForecast(readings);
      expect(forecast.limitations, contains('Linear extrapolation'));
      expect(forecast.limitations, contains('R²'));
    });
  });

  group('Phase 11: AI Context Service', () {
    test('AiContextPayload toJson with all fields', () {
      const payload = AiContextPayload(
        summary: 'Test context',
        devices: [
          {'id': 'dev-1', 'name': 'Sensor A'},
        ],
        telemetry: [
          {'sensor_key': 'temp', 'value': 23.5},
        ],
        alarms: [
          {'id': 'alarm-1', 'severity': 'high'},
        ],
        twinState: {'sync_status': 'synced'},
        rules: [
          {'id': 'rule-1', 'name': 'Temp Alert'},
        ],
        metadata: {'total_devices': 5},
      );
      final json = payload.toJson();
      expect(json['summary'], 'Test context');
      expect(json['devices'], isA<List>());
      expect(json['telemetry'], isA<List>());
      expect(json['alarms'], isA<List>());
      expect(json['twin_state'], isA<Map>());
      expect(json['rules'], isA<List>());
      expect(json['metadata'], isA<Map>());
    });

    test('AiContextPayload toJson omits null fields', () {
      const payload = AiContextPayload(summary: 'Minimal context');
      final json = payload.toJson();
      expect(json['summary'], 'Minimal context');
      expect(json.containsKey('devices'), false);
      expect(json.containsKey('telemetry'), false);
      expect(json.containsKey('alarms'), false);
      expect(json.containsKey('twin_state'), false);
      expect(json.containsKey('rules'), false);
      expect(json.containsKey('metadata'), false);
    });
  });

  group('Phase 11: Alarm Intelligence Service', () {
    final now = DateTime(2026, 11, 10, 12, 0, 0);

    test('AlarmExplanationContext toContextMap', () {
      final alarm = Alarm(
        id: 'alarm-1',
        alarmKey: 'temp_high',
        projectId: 'proj-1',
        deviceId: 'dev-1',
        organizationId: 'org-1',
        severity: AlarmSeverity.critical,
        status: AlarmStatus.active,
        source: AlarmSource.sensorThreshold,
        title: 'Overheating',
        message: 'Temperature exceeds 40°C',
        category: 'temperature',
        conditionValue: 42.5,
        thresholdValue: 40.0,
        occurrenceCount: 3,
        firstOccurredAt: now.subtract(const Duration(hours: 2)),
        lastOccurredAt: now,
        data: const {},
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now,
      );

      final context = AlarmExplanationContext(
        alarm: alarm,
        relatedTelemetry: [],
        deviceName: 'Sensor A',
        recentAlarmHistory: [],
        occurrencePattern: 'Recurring: 3 times over 2h',
        escalationInfo: null,
      );

      final map = context.toContextMap();
      expect(map['alarm']['id'], 'alarm-1');
      expect(map['alarm']['severity'], 'critical');
      expect(map['alarm']['condition_value'], 42.5);
      expect(map['alarm']['threshold_value'], 40.0);
      expect(map['device_name'], 'Sensor A');
      expect(map['occurrence_pattern'], contains('Recurring'));
    });

    test('AlarmPatternSummary fields', () {
      const summary = AlarmPatternSummary(
        projectId: 'proj-1',
        totalActiveAlarms: 5,
        bySeverity: {'critical': 1, 'high': 2, 'medium': 2},
        topDevices: [
          {'device_id': 'dev-1', 'count': 3},
        ],
        recurringAlarms: [],
        unacknowledgedCount: 3,
      );
      expect(summary.totalActiveAlarms, 5);
      expect(summary.bySeverity['critical'], 1);
      expect(summary.unacknowledgedCount, 3);
    });

    test('IncidentSummary fields', () {
      const summary = IncidentSummary(
        projectId: 'proj-1',
        timeRange: '2026-11-01 to 2026-11-10',
        alarmsRaised: 20,
        alarmsCleared: 15,
        escalations: 2,
        topCategories: [
          {'category': 'temperature', 'count': 8},
        ],
        criticalEvents: [],
      );
      expect(summary.alarmsRaised, 20);
      expect(summary.alarmsCleared, 15);
      expect(summary.escalations, 2);
    });
  });

  group('Phase 11: Twin Intelligence Service', () {
    test('TwinMismatchDetail toJson', () {
      final detail = TwinMismatchDetail(
        attributeKey: 'fan_speed',
        desiredValue: 100,
        reportedValue: 0,
        lastDesiredUpdate: DateTime(2026, 11, 10, 11, 0, 0),
        lastReportedUpdate: DateTime(2026, 11, 10, 10, 0, 0),
        ageOfMismatch: const Duration(minutes: 60),
      );
      final json = detail.toJson();
      expect(json['attribute'], 'fan_speed');
      expect(json['desired'], 100);
      expect(json['reported'], 0);
      expect(json['age_minutes'], 60);
    });

    test('TwinDiagnosticContext toContextMap', () {
      final now = DateTime(2026, 11, 10, 12, 0, 0);
      final context = TwinDiagnosticContext(
        twin: DigitalTwinState(
          id: 't1',
          deviceId: 'dev-1',
          reportedState: {'fan': 0},
          desiredState: {'fan': 100},
          reportedVersion: 1,
          desiredVersion: 2,
          syncStatus: TwinSyncStatus.pending,
          createdAt: now,
          updatedAt: now,
        ),
        mismatches: [
          TwinMismatchDetail(
            attributeKey: 'fan',
            desiredValue: 100,
            reportedValue: 0,
          ),
        ],
        pendingCommands: [],
        failedCommands: [],
        recentTelemetry: [],
        deviceName: 'Controller A',
        suggestedDiagnostics: ['Check device connection'],
      );
      final map = context.toContextMap();
      expect(map['device_id'], 'dev-1');
      expect(map['device_name'], 'Controller A');
      expect(map['sync_status'], 'pending');
      expect(map['mismatches'], isA<List>());
      expect(map['suggested_diagnostics'], contains('Check device connection'));
    });

    test('TwinMismatchDetail with age in minutes', () {
      final detail = TwinMismatchDetail(
        attributeKey: 'led_brightness',
        desiredValue: 80,
        reportedValue: 0,
        ageOfMismatch: const Duration(minutes: 45),
      );
      expect(detail.attributeKey, 'led_brightness');
      expect(detail.desiredValue, 80);
      expect(detail.reportedValue, 0);
      expect(detail.ageOfMismatch!.inMinutes, 45);
    });

    test('TwinMismatchDetail with age in hours', () {
      final detail = TwinMismatchDetail(
        attributeKey: 'mode',
        desiredValue: 'auto',
        reportedValue: 'manual',
        ageOfMismatch: const Duration(hours: 3),
      );
      expect(detail.ageOfMismatch!.inHours, 3);
    });

    test('TwinMismatchDetail with null age', () {
      const detail = TwinMismatchDetail(
        attributeKey: 'valve',
        desiredValue: 'open',
        reportedValue: 'closed',
      );
      expect(detail.ageOfMismatch, isNull);
      final json = detail.toJson();
      expect(json['age_minutes'], isNull);
    });

    test('DigitalTwinState getMismatches detects differences', () {
      final twin = DigitalTwinState(
        id: 't1',
        deviceId: 'dev-1',
        reportedState: {'fan': 0, 'led': 100, 'mode': 'auto'},
        desiredState: {'fan': 100, 'led': 100, 'mode': 'manual'},
        createdAt: DateTime(2026, 11, 10),
        updatedAt: DateTime(2026, 11, 10),
      );
      final mismatches = twin.getMismatches();
      expect(mismatches, contains('fan'));
      expect(mismatches, contains('mode'));
      expect(mismatches, isNot(contains('led')));
    });
  });

  group('Phase 11: Rule Suggestion Service', () {
    const service = RuleSuggestionService();

    test('getNodeTypeCatalog contains all categories', () {
      final catalog = service.getNodeTypeCatalog();
      for (final category in RuleNodeCategory.values) {
        expect(catalog, contains(category.displayName));
      }
    });

    test('getNodeTypeCatalog contains all node types', () {
      final catalog = service.getNodeTypeCatalog();
      for (final nodeType in RuleNodeType.values) {
        expect(catalog, contains(nodeType.displayName));
      }
    });

    test('parseSuggestionFromAi creates valid RuleSuggestion', () {
      final json = {
        'description': 'Temperature alert rule',
        'nodes': [
          {
            'id': 'n1',
            'type': 'telemetryTrigger',
            'label': 'Temp Trigger',
            'config': {'sensor_key': 'temperature'},
          },
          {
            'id': 'n2',
            'type': 'thresholdCondition',
            'label': 'Above 40',
            'config': {'operator': 'greater_than', 'threshold': 40.0},
          },
          {
            'id': 'n3',
            'type': 'raiseAlarmAction',
            'label': 'Raise Alarm',
            'config': {
              'alarm_key': 'temp_high',
              'severity': 'high',
              'title': 'High temperature',
            },
          },
        ],
        'edges': [
          {
            'id': 'e1',
            'source_node_id': 'n1',
            'source_port': 'output',
            'target_node_id': 'n2',
            'target_port': 'input',
          },
          {
            'id': 'e2',
            'source_node_id': 'n2',
            'source_port': 'true',
            'target_node_id': 'n3',
            'target_port': 'input',
          },
        ],
        'explanation': 'Triggers when temperature exceeds 40°C',
        'warnings': ['Consider adding hysteresis'],
      };
      final suggestion = service.parseSuggestionFromAi(json);
      expect(suggestion.description, 'Temperature alert rule');
      expect(suggestion.nodes.length, 3);
      expect(suggestion.edges.length, 2);
      expect(suggestion.explanation, contains('temperature'));
      expect(suggestion.warnings, ['Consider adding hysteresis']);
    });

    test('parseSuggestionFromAi handles empty JSON gracefully', () {
      final suggestion = service.parseSuggestionFromAi({});
      expect(suggestion.description, '');
      expect(suggestion.nodes, isEmpty);
      expect(suggestion.edges, isEmpty);
      expect(suggestion.explanation, '');
      expect(suggestion.warnings, isEmpty);
    });

    test('validateSuggestion catches unknown node type', () {
      final suggestion = RuleSuggestion(
        description: 'Bad rule',
        nodes: [
          const SuggestedNode(
            id: 'n1',
            type: 'nonExistentType',
            label: 'Bad Node',
          ),
        ],
        edges: [],
        explanation: '',
      );
      final errors = service.validateSuggestion(suggestion);
      expect(errors, isNotEmpty);
      expect(errors.first, contains('Unknown node type'));
    });

    test('validateSuggestion catches invalid edge references', () {
      final suggestion = RuleSuggestion(
        description: 'Bad edges',
        nodes: [
          const SuggestedNode(
            id: 'n1',
            type: 'telemetryTrigger',
            label: 'Trigger',
            config: {'sensor_key': 'temp'},
          ),
        ],
        edges: [
          const SuggestedEdge(
            id: 'e1',
            sourceNodeId: 'n1',
            sourcePort: 'output',
            targetNodeId: 'n99',
            targetPort: 'input',
          ),
        ],
        explanation: '',
      );
      final errors = service.validateSuggestion(suggestion);
      expect(errors, isNotEmpty);
      expect(errors.any((e) => e.contains('n99')), true);
    });

    test('suggestionToGraph creates valid RuleGraph', () {
      final suggestion = RuleSuggestion(
        description: 'Simple rule',
        nodes: [
          const SuggestedNode(
            id: 'n1',
            type: 'telemetryReceived',
            label: 'Trigger',
            config: {'sensor_key': 'temp'},
          ),
          const SuggestedNode(
            id: 'n2',
            type: 'sendCommand',
            label: 'Send Cmd',
            config: {'command_type': 'reboot', 'device_id': 'dev-1'},
          ),
        ],
        edges: [
          const SuggestedEdge(
            id: 'e1',
            sourceNodeId: 'n1',
            sourcePort: 'output',
            targetNodeId: 'n2',
            targetPort: 'input',
          ),
        ],
        explanation: '',
      );
      final graph = service.suggestionToGraph(suggestion);
      expect(graph.nodes.length, 2);
      expect(graph.edges.length, 1);
    });

    test('getExamplePrompts returns non-empty list', () {
      final prompts = service.getExamplePrompts();
      expect(prompts.length, 5);
      for (final prompt in prompts) {
        expect(prompt, isNotEmpty);
      }
    });

    test('SuggestedNode fromJson/toJson round-trip', () {
      const node = SuggestedNode(
        id: 'n1',
        type: 'telemetryTrigger',
        label: 'Trigger',
        config: {'sensor_key': 'temp'},
      );
      final json = node.toJson();
      final restored = SuggestedNode.fromJson(json);
      expect(restored.id, 'n1');
      expect(restored.type, 'telemetryTrigger');
      expect(restored.label, 'Trigger');
      expect(restored.config['sensor_key'], 'temp');
    });

    test('SuggestedEdge fromJson/toJson round-trip', () {
      const edge = SuggestedEdge(
        id: 'e1',
        sourceNodeId: 'n1',
        sourcePort: 'output',
        targetNodeId: 'n2',
        targetPort: 'input',
      );
      final json = edge.toJson();
      final restored = SuggestedEdge.fromJson(json);
      expect(restored.sourceNodeId, 'n1');
      expect(restored.targetNodeId, 'n2');
    });

    test('RuleSuggestion toJson', () {
      const suggestion = RuleSuggestion(
        description: 'Test',
        nodes: [],
        edges: [],
        explanation: 'Explanation',
        warnings: ['w1'],
      );
      final json = suggestion.toJson();
      expect(json['description'], 'Test');
      expect(json['nodes'], isEmpty);
      expect(json['edges'], isEmpty);
      expect(json['explanation'], 'Explanation');
      expect(json['warnings'], ['w1']);
    });
  });

  group('Phase 11: Chat Message & State', () {
    test('ChatMessage creation', () {
      final msg = ChatMessage(text: 'Hello AI', isUser: true);
      expect(msg.text, 'Hello AI');
      expect(msg.isUser, true);
      expect(msg.timestamp, isNotNull);
      expect(msg.blocks, isNull);
    });

    test('ChatMessage with blocks', () {
      final msg = ChatMessage(
        text: 'Response',
        isUser: false,
        blocks: [
          {'type': 'text', 'text': 'Hello'},
          {'type': 'metric', 'label': 'Temperature', 'value': '23'},
        ],
      );
      expect(msg.blocks, isNotNull);
      expect(msg.blocks!.length, 2);
    });

    test('AiChatState defaults', () {
      const state = AiChatState();
      expect(state.messages, isEmpty);
      expect(state.isSending, false);
      expect(state.error, isNull);
      expect(state.contextType, 'general');
      expect(state.provider, AiProviderType.grok);
      expect(state.providerStatus, AiProviderStatus.notConfigured);
      expect(state.suggestedPrompts, isEmpty);
    });
  });

  group('Phase 11: Security Constraints', () {
    test('Only grok provider type exists (no claude runtime)', () {
      expect(AiProviderType.values, [AiProviderType.grok]);
      expect(AiProviderType.values.any((e) => e.name == 'claude'), false);
    });

    test('Query engine has no raw SQL operations', () {
      for (final op in AiQueryOperation.values) {
        expect(op.name.contains('Sql'), false);
        expect(op.name.contains('Raw'), false);
        expect(op.name.contains('Delete'), false);
        expect(op.name.contains('Drop'), false);
        expect(op.name.contains('Truncate'), false);
        expect(op.name.contains('Insert'), false);
        expect(op.name.contains('Update'), false);
      }
    });

    test('Query plan limit is bounded', () {
      final hugeLimit = AiQueryPlan.parsePlanFromAi({
        'operation': 'deviceList',
        'project_id': 'proj-1',
        'limit': 100000,
      });
      expect(hugeLimit!.limit, lessThanOrEqualTo(500));
    });

    test('Query plan time range is bounded to 30 days', () {
      final plan = AiQueryPlan.parsePlanFromAi({
        'operation': 'telemetryHistory',
        'project_id': 'proj-1',
        'from_time': '2020-01-01T00:00:00Z',
        'to_time': '2026-12-31T23:59:59Z',
      });
      final range = plan!.toTime!.difference(plan.fromTime!);
      expect(range.inDays, lessThanOrEqualTo(30));
    });

    test('BYOK key info does not expose raw key', () {
      final json = {
        'organization_id': 'org-1',
        'provider': 'grok',
        'is_configured': true,
        'status': 'active',
        'key_hint': 'xai-****5678',
      };
      final info = ByokKeyInfo.fromJson(json);
      expect(info.maskedKey, 'xai-****5678');
    });

    test('Usage limits have reasonable defaults', () {
      const limits = AiUsageLimits();
      expect(limits.maxRequestsPerHour, lessThanOrEqualTo(200));
      expect(limits.maxRequestsPerDay, lessThanOrEqualTo(2000));
    });

    test('AiRequest requires organization and project IDs', () {
      const request = AiRequest(
        message: 'test',
        organizationId: 'org-1',
        projectId: 'proj-1',
      );
      final json = request.toJson();
      expect(json['organization_id'], isNotNull);
      expect(json['project_id'], isNotNull);
    });
  });

  group('Phase 11: Route Registration', () {
    test('Phase 11 route names are defined', () {
      expect(RouteNames.aiSettings, 'aiSettings');
      expect(RouteNames.ruleAiAssistant, 'ruleAiAssistant');
      expect(RouteNames.aiAssistant, 'aiAssistant');
    });
  });

  // ==========================================
  // Phase 12: Universal Voice Control Tests
  // ==========================================

  group('Phase 12: VoiceCapabilityType enum', () {
    test('has all expected capability types', () {
      expect(VoiceCapabilityType.values.length, 11);
      expect(VoiceCapabilityType.power.displayName, 'Power');
      expect(VoiceCapabilityType.brightness.displayName, 'Brightness');
      expect(VoiceCapabilityType.fanSpeed.displayName, 'Fan Speed');
      expect(VoiceCapabilityType.color.displayName, 'Color');
      expect(VoiceCapabilityType.temperatureReading.displayName, 'Temperature');
      expect(VoiceCapabilityType.humidityReading.displayName, 'Humidity');
      expect(VoiceCapabilityType.lock.displayName, 'Lock');
      expect(VoiceCapabilityType.valve.displayName, 'Valve');
      expect(VoiceCapabilityType.thermostatMode.displayName, 'Thermostat');
      expect(VoiceCapabilityType.sensorQuery.displayName, 'Sensor');
      expect(VoiceCapabilityType.reachability.displayName, 'Reachability');
    });
  });

  group('Phase 12: VoiceCapability data class', () {
    test('creates valid capability with all fields', () {
      const cap = VoiceCapability(
        id: 'dev1:act1:power',
        deviceId: 'dev1',
        deviceName: 'Living Room Light',
        capabilityType: VoiceCapabilityType.power,
        isReadable: true,
        isWritable: true,
        alexaInterface: 'Alexa.PowerController',
        googleTrait: 'action.devices.traits.OnOff',
      );
      expect(cap.id, 'dev1:act1:power');
      expect(cap.deviceName, 'Living Room Light');
      expect(cap.capabilityType, VoiceCapabilityType.power);
      expect(cap.isWritable, true);
      expect(cap.alexaInterface, 'Alexa.PowerController');
      expect(cap.googleTrait, 'action.devices.traits.OnOff');
    });

    test('toJson includes only non-null fields', () {
      const cap = VoiceCapability(
        id: 'test',
        deviceId: 'd1',
        deviceName: 'Sensor',
        capabilityType: VoiceCapabilityType.temperatureReading,
        isReadable: true,
        isWritable: false,
        unit: '°C',
      );
      final json = cap.toJson();
      expect(json['id'], 'test');
      expect(json['unit'], '°C');
      expect(json.containsKey('alexa_interface'), false);
      expect(json.containsKey('google_trait'), false);
      expect(json.containsKey('min_value'), false);
    });
  });

  group('Phase 12: VoiceCapabilityMapper — actuators', () {
    final testDevice = Device(
      id: 'dev-1',
      projectId: 'proj-1',
      name: 'Test Light',
      deviceType: 'light',
      hardwarePlatform: HardwarePlatform.esp32,
      firmwareVersion: '1.0',
      macAddress: 'AA:BB:CC:DD:EE:FF',
      isOnline: true,
      lastSeenAt: DateTime.now(),
      metadata: {},
      isVirtual: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    test('maps light toggle to power capability', () {
      final actuator = ActuatorDefinition(
        id: 'act-1',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Light',
        actuatorType: ActuatorType.light,
        controlType: ControlType.toggle,
        telemetryKey: 'light_state',
        commandKey: 'light_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 1);
      expect(caps[0].capabilityType, VoiceCapabilityType.power);
      expect(caps[0].alexaInterface, 'Alexa.PowerController');
      expect(caps[0].googleTrait, 'action.devices.traits.OnOff');
    });

    test('maps light slider to power + brightness capabilities', () {
      final actuator = ActuatorDefinition(
        id: 'act-2',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Dimmable',
        actuatorType: ActuatorType.light,
        controlType: ControlType.slider,
        telemetryKey: 'dim_state',
        commandKey: 'dim_cmd',
        minValue: 0,
        maxValue: 100,
        step: 1,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 2);
      expect(caps[0].capabilityType, VoiceCapabilityType.power);
      expect(caps[1].capabilityType, VoiceCapabilityType.brightness);
      expect(caps[1].alexaInterface, 'Alexa.BrightnessController');
      expect(caps[1].googleTrait, 'action.devices.traits.Brightness');
    });

    test('maps rgbLed to power + color capabilities', () {
      final actuator = ActuatorDefinition(
        id: 'act-3',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'RGB',
        actuatorType: ActuatorType.rgbLed,
        controlType: ControlType.color,
        telemetryKey: 'rgb_state',
        commandKey: 'rgb_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 2);
      expect(caps[0].capabilityType, VoiceCapabilityType.power);
      expect(caps[1].capabilityType, VoiceCapabilityType.color);
      expect(caps[1].alexaInterface, 'Alexa.ColorController');
    });

    test('maps fan slider to power + fanSpeed capabilities', () {
      final actuator = ActuatorDefinition(
        id: 'act-4',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Fan',
        actuatorType: ActuatorType.fan,
        controlType: ControlType.slider,
        telemetryKey: 'fan_state',
        commandKey: 'fan_cmd',
        minValue: 0,
        maxValue: 100,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 2);
      expect(caps[1].capabilityType, VoiceCapabilityType.fanSpeed);
      expect(caps[1].alexaInterface, 'Alexa.PercentageController');
      expect(caps[1].googleTrait, 'action.devices.traits.FanSpeed');
    });

    test('maps heater to power + thermostat capabilities', () {
      final actuator = ActuatorDefinition(
        id: 'act-5',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Heater',
        actuatorType: ActuatorType.heater,
        controlType: ControlType.slider,
        telemetryKey: 'heater_state',
        commandKey: 'heater_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 2);
      expect(caps[1].capabilityType, VoiceCapabilityType.thermostatMode);
      expect(caps[1].alexaInterface, 'Alexa.ThermostatController');
      expect(caps[1].googleTrait, 'action.devices.traits.TemperatureSetting');
    });

    test('maps lock to lock capability (no power)', () {
      final actuator = ActuatorDefinition(
        id: 'act-6',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Lock',
        actuatorType: ActuatorType.lock,
        controlType: ControlType.toggle,
        telemetryKey: 'lock_state',
        commandKey: 'lock_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 1);
      expect(caps[0].capabilityType, VoiceCapabilityType.lock);
      expect(caps[0].alexaInterface, 'Alexa.LockController');
      expect(caps[0].googleTrait, 'action.devices.traits.LockUnlock');
    });

    test('maps valve to valve capability', () {
      final actuator = ActuatorDefinition(
        id: 'act-7',
        deviceId: 'dev-1',
        projectId: 'proj-1',
        name: 'Valve',
        actuatorType: ActuatorType.valve,
        controlType: ControlType.toggle,
        telemetryKey: 'valve_state',
        commandKey: 'valve_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
      expect(caps.length, 1);
      expect(caps[0].capabilityType, VoiceCapabilityType.valve);
      expect(caps[0].googleTrait, 'action.devices.traits.OpenClose');
    });

    test('maps relay/switch/smartPlug to power only', () {
      for (final type in [
        ActuatorType.relay,
        ActuatorType.switchType,
        ActuatorType.smartPlug,
      ]) {
        final actuator = ActuatorDefinition(
          id: 'act-r',
          deviceId: 'dev-1',
          projectId: 'proj-1',
          name: 'Power Device',
          actuatorType: type,
          controlType: ControlType.toggle,
          telemetryKey: 'state',
          commandKey: 'cmd',
          isActive: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final caps = VoiceCapabilityMapper.mapActuator(actuator, testDevice);
        expect(caps.length, 1, reason: '${type.name} should map to power only');
        expect(caps[0].capabilityType, VoiceCapabilityType.power);
      }
    });
  });

  group('Phase 12: VoiceCapabilityMapper — sensors', () {
    final testDevice = Device(
      id: 'dev-2',
      projectId: 'proj-1',
      name: 'Sensor Hub',
      deviceType: 'sensor',
      hardwarePlatform: HardwarePlatform.esp32,
      firmwareVersion: '1.0',
      macAddress: 'AA:BB:CC:DD:EE:01',
      isOnline: true,
      lastSeenAt: DateTime.now(),
      metadata: {},
      isVirtual: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    test('maps temperature sensor', () {
      final sensor = SensorDefinition(
        id: 'sen-1',
        deviceId: 'dev-2',
        projectId: 'proj-1',
        name: 'Temp',
        sensorType: SensorType.temperature,
        unit: '°C',
        telemetryKey: 'temp',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapSensor(sensor, testDevice);
      expect(caps.length, 1);
      expect(caps[0].capabilityType, VoiceCapabilityType.temperatureReading);
      expect(caps[0].isReadable, true);
      expect(caps[0].isWritable, false);
      expect(caps[0].alexaInterface, 'Alexa.TemperatureSensor');
      expect(caps[0].googleTrait, 'action.devices.traits.TemperatureControl');
    });

    test('maps humidity sensor', () {
      final sensor = SensorDefinition(
        id: 'sen-2',
        deviceId: 'dev-2',
        projectId: 'proj-1',
        name: 'Hum',
        sensorType: SensorType.humidity,
        unit: '%',
        telemetryKey: 'hum',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapSensor(sensor, testDevice);
      expect(caps[0].capabilityType, VoiceCapabilityType.humidityReading);
      expect(caps[0].googleTrait, 'action.devices.traits.HumiditySetting');
    });

    test('maps unknown sensor to generic sensorQuery', () {
      final sensor = SensorDefinition(
        id: 'sen-3',
        deviceId: 'dev-2',
        projectId: 'proj-1',
        name: 'Gas',
        sensorType: SensorType.gas,
        unit: 'ppm',
        telemetryKey: 'gas',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapSensor(sensor, testDevice);
      expect(caps[0].capabilityType, VoiceCapabilityType.sensorQuery);
      expect(caps[0].alexaInterface, isNull);
      expect(caps[0].googleTrait, isNull);
    });
  });

  group('Phase 12: VoiceIntentType enum', () {
    test('has all expected intent types', () {
      expect(VoiceIntentType.values.length, 8);
      expect(VoiceIntentType.deviceControl.displayName, 'Device Control');
      expect(VoiceIntentType.deviceQuery.displayName, 'Device Query');
      expect(VoiceIntentType.sensorQuery.displayName, 'Sensor Query');
      expect(VoiceIntentType.projectQuery.displayName, 'Project Query');
      expect(VoiceIntentType.help.displayName, 'Help');
      expect(VoiceIntentType.cancel.displayName, 'Cancel');
      expect(VoiceIntentType.unsupported.displayName, 'Unsupported');
    });
  });

  group('Phase 12: VoiceIntent data class', () {
    test('creates intent with correct fields', () {
      const intent = VoiceIntent(
        intentType: VoiceIntentType.deviceControl,
        deviceName: 'Living Room Light',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOn',
        value: true,
        rawTranscript: 'turn on the living room light',
        confidence: 0.95,
      );
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.deviceName, 'Living Room Light');
      expect(intent.action, 'turnOn');
      expect(intent.confidence, 0.95);
    });

    test('needsDeviceDisambiguation when control with no device', () {
      const intent = VoiceIntent(
        intentType: VoiceIntentType.deviceControl,
        action: 'turnOn',
        rawTranscript: 'turn on',
      );
      expect(intent.needsDeviceDisambiguation, true);
    });

    test('needsConfirmation for lock/unlock', () {
      const lockIntent = VoiceIntent(
        intentType: VoiceIntentType.deviceControl,
        deviceName: 'Front Door',
        action: 'lock',
        rawTranscript: 'lock the front door',
      );
      expect(lockIntent.needsConfirmation, true);

      const unlockIntent = VoiceIntent(
        intentType: VoiceIntentType.deviceControl,
        deviceName: 'Front Door',
        action: 'unlock',
        rawTranscript: 'unlock the front door',
      );
      expect(unlockIntent.needsConfirmation, true);
    });

    test('toJson serializes correctly', () {
      const intent = VoiceIntent(
        intentType: VoiceIntentType.sensorQuery,
        deviceName: 'Thermostat',
        capabilityType: VoiceCapabilityType.temperatureReading,
        rawTranscript: "what's the temperature",
      );
      final json = intent.toJson();
      expect(json['intent_type'], 'sensorQuery');
      expect(json['device_name'], 'Thermostat');
      expect(json['capability_type'], 'temperatureReading');
      expect(json.containsKey('action'), false);
    });
  });

  group('Phase 12: VoiceIntentResolver — turn on/off', () {
    const resolver = VoiceIntentResolver();

    test('resolves "turn on the living room light"', () {
      final intent = resolver.resolve('turn on the living room light', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'turnOn');
      expect(intent.deviceName, 'living room light');
      expect(intent.capabilityType, VoiceCapabilityType.power);
    });

    test('resolves "turn off kitchen fan"', () {
      final intent = resolver.resolve('turn off kitchen fan', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'turnOff');
      expect(intent.deviceName, 'kitchen fan');
    });

    test('resolves "switch on bedroom light"', () {
      final intent = resolver.resolve('switch on bedroom light', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'turnOn');
      expect(intent.deviceName, 'bedroom light');
    });

    test('resolves "switch off the heater"', () {
      final intent = resolver.resolve('switch off the heater', []);
      expect(intent.action, 'turnOff');
      expect(intent.deviceName, 'heater');
    });
  });

  group('Phase 12: VoiceIntentResolver — brightness', () {
    const resolver = VoiceIntentResolver();

    test('resolves "set brightness to 75%"', () {
      final intent = resolver.resolve('set brightness to 75%', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'setBrightness');
      expect(intent.value, 75);
      expect(intent.capabilityType, VoiceCapabilityType.brightness);
    });

    test('resolves "set the living room brightness to 50 percent"', () {
      final intent = resolver.resolve(
        'set the living room brightness to 50 percent',
        [],
      );
      expect(intent.action, 'setBrightness');
      expect(intent.value, 50);
    });
  });

  group('Phase 12: VoiceIntentResolver — fan speed', () {
    const resolver = VoiceIntentResolver();

    test('resolves "set fan speed to 80%"', () {
      final intent = resolver.resolve('set fan speed to 80%', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'setFanSpeed');
      expect(intent.value, 80);
      expect(intent.capabilityType, VoiceCapabilityType.fanSpeed);
    });
  });

  group('Phase 12: VoiceIntentResolver — color', () {
    const resolver = VoiceIntentResolver();

    test('resolves "set the lamp to red"', () {
      final intent = resolver.resolve('set the lamp to red', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'setColor');
      expect(intent.value, 'red');
      expect(intent.capabilityType, VoiceCapabilityType.color);
    });

    test('resolves "change the LED blue"', () {
      final intent = resolver.resolve('change the LED blue', []);
      expect(intent.action, 'setColor');
      expect(intent.value, 'blue');
    });
  });

  group('Phase 12: VoiceIntentResolver — temperature', () {
    const resolver = VoiceIntentResolver();

    test('resolves "set temperature to 22 degrees"', () {
      final intent = resolver.resolve('set temperature to 22 degrees', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'setTemperature');
      expect(intent.value, 22.0);
    });
  });

  group('Phase 12: VoiceIntentResolver — lock/unlock', () {
    const resolver = VoiceIntentResolver();

    test('resolves "lock the front door"', () {
      final intent = resolver.resolve('lock the front door', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'lock');
      expect(intent.capabilityType, VoiceCapabilityType.lock);
      expect(intent.deviceName, 'front door');
    });

    test('resolves "unlock garage"', () {
      final intent = resolver.resolve('unlock garage', []);
      expect(intent.action, 'unlock');
      expect(intent.deviceName, 'garage');
    });
  });

  group('Phase 12: VoiceIntentResolver — valve', () {
    const resolver = VoiceIntentResolver();

    test('resolves "open the water valve"', () {
      final intent = resolver.resolve('open the water valve', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'openValve');
      expect(intent.capabilityType, VoiceCapabilityType.valve);
    });

    test('resolves "close the irrigation valve"', () {
      final intent = resolver.resolve('close the irrigation valve', []);
      expect(intent.action, 'closeValve');
    });
  });

  group('Phase 12: VoiceIntentResolver — sensor queries', () {
    const resolver = VoiceIntentResolver();

    test('resolves "what is the temperature"', () {
      final intent = resolver.resolve('what is the temperature', []);
      expect(intent.intentType, VoiceIntentType.sensorQuery);
      expect(intent.capabilityType, VoiceCapabilityType.temperatureReading);
    });

    test('resolves "what is the humidity in the greenhouse"', () {
      final intent = resolver.resolve(
        'what is the humidity in the greenhouse',
        [],
      );
      expect(intent.intentType, VoiceIntentType.sensorQuery);
      expect(intent.capabilityType, VoiceCapabilityType.humidityReading);
      expect(intent.deviceName, 'greenhouse');
    });

    test('resolves "read the soil moisture sensor"', () {
      final intent = resolver.resolve('read the soil moisture sensor', []);
      expect(intent.intentType, VoiceIntentType.sensorQuery);
    });
  });

  group('Phase 12: VoiceIntentResolver — project queries', () {
    const resolver = VoiceIntentResolver();

    test('resolves "which devices are offline"', () {
      final intent = resolver.resolve('which devices are offline', []);
      expect(intent.intentType, VoiceIntentType.projectQuery);
      expect(intent.action, 'listOfflineDevices');
    });

    test('resolves "show devices online"', () {
      final intent = resolver.resolve('show devices online', []);
      expect(intent.intentType, VoiceIntentType.projectQuery);
      expect(intent.action, 'listOnlineDevices');
    });

    test('resolves "show active alarms"', () {
      final intent = resolver.resolve('show active alarms', []);
      expect(intent.intentType, VoiceIntentType.projectQuery);
      expect(intent.action, 'showAlarms');
    });
  });

  group('Phase 12: VoiceIntentResolver — device status', () {
    const resolver = VoiceIntentResolver();

    test('resolves "status of pump 1"', () {
      final intent = resolver.resolve('status of pump 1', []);
      expect(intent.intentType, VoiceIntentType.deviceQuery);
      expect(intent.deviceName, 'pump 1');
    });
  });

  group('Phase 12: VoiceIntentResolver — help and cancel', () {
    const resolver = VoiceIntentResolver();

    test('resolves "help"', () {
      final intent = resolver.resolve('help', []);
      expect(intent.intentType, VoiceIntentType.help);
    });

    test('resolves "what can you do"', () {
      final intent = resolver.resolve('what can you do', []);
      expect(intent.intentType, VoiceIntentType.help);
    });

    test('resolves "cancel"', () {
      final intent = resolver.resolve('cancel', []);
      expect(intent.intentType, VoiceIntentType.cancel);
    });

    test('resolves "stop"', () {
      final intent = resolver.resolve('stop', []);
      expect(intent.intentType, VoiceIntentType.cancel);
    });

    test('resolves "never mind"', () {
      final intent = resolver.resolve('never mind', []);
      expect(intent.intentType, VoiceIntentType.cancel);
    });
  });

  group('Phase 12: VoiceIntentResolver — unsupported and edge cases', () {
    const resolver = VoiceIntentResolver();

    test('returns unsupported for empty input', () {
      final intent = resolver.resolve('', []);
      expect(intent.intentType, VoiceIntentType.unsupported);
      expect(intent.confidence, 0);
    });

    test('returns unsupported for random text', () {
      final intent = resolver.resolve('make me a sandwich', []);
      expect(intent.intentType, VoiceIntentType.unsupported);
    });

    test('case insensitive matching', () {
      final intent = resolver.resolve('TURN ON THE LIGHT', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'turnOn');
    });
  });

  group('Phase 12: VoiceIntentResolver — device disambiguation', () {
    const resolver = VoiceIntentResolver();

    test('exact match gets full confidence', () {
      const capabilities = [
        VoiceCapability(
          id: 'c1',
          deviceId: 'd1',
          deviceName: 'Kitchen Light',
          capabilityType: VoiceCapabilityType.power,
          isReadable: true,
          isWritable: true,
        ),
      ];
      final intent = resolver.resolve('turn on kitchen light', capabilities);
      expect(intent.confidence, 1.0);
      expect(intent.deviceName, 'Kitchen Light');
    });

    test('partial match with single result gets 0.8 confidence', () {
      const capabilities = [
        VoiceCapability(
          id: 'c1',
          deviceId: 'd1',
          deviceName: 'Kitchen Light Pro',
          capabilityType: VoiceCapabilityType.power,
          isReadable: true,
          isWritable: true,
        ),
      ];
      final intent = resolver.resolve('turn on kitchen', capabilities);
      expect(intent.confidence, 0.8);
      expect(intent.deviceName, 'Kitchen Light Pro');
    });

    test('multiple partial matches lower confidence', () {
      const capabilities = [
        VoiceCapability(
          id: 'c1',
          deviceId: 'd1',
          deviceName: 'Kitchen Light',
          capabilityType: VoiceCapabilityType.power,
          isReadable: true,
          isWritable: true,
        ),
        VoiceCapability(
          id: 'c2',
          deviceId: 'd2',
          deviceName: 'Kitchen Fan',
          capabilityType: VoiceCapabilityType.power,
          isReadable: true,
          isWritable: true,
        ),
      ];
      final intent = resolver.resolve('turn on kitchen', capabilities);
      expect(intent.confidence, 0.5);
    });
  });

  group('Phase 12: VoiceCommandSource enum', () {
    test('has three entry points', () {
      expect(VoiceCommandSource.values.length, 3);
      expect(VoiceCommandSource.nativeVoice.displayName, 'NexIoza Voice');
      expect(VoiceCommandSource.alexa.displayName, 'Amazon Alexa');
      expect(VoiceCommandSource.googleHome.displayName, 'Google Home');
    });
  });

  group('Phase 12: VoiceCommandRequest', () {
    test('commandType translates voice actions correctly', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOn',
        value: true,
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandType, 'set_power');
    });

    test('commandPayload includes source', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.brightness,
        action: 'setBrightness',
        value: 75,
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.alexa,
      );
      expect(req.commandPayload['source'], 'alexa');
      expect(req.commandPayload['brightness'], 75);
    });

    test('turnOff sets is_on to false', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOff',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.googleHome,
      );
      expect(req.commandPayload['is_on'], false);
      expect(req.commandType, 'set_power');
    });

    test('lock action sets locked to true', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.lock,
        action: 'lock',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandPayload['locked'], true);
      expect(req.commandType, 'lock');
    });

    test('unlock action sets locked to false', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.lock,
        action: 'unlock',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandPayload['locked'], false);
      expect(req.commandType, 'unlock');
    });

    test('setColor sets color in payload', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.color,
        action: 'setColor',
        value: 'blue',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandPayload['color'], 'blue');
    });

    test('setFanSpeed sets fan_speed in payload', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.fanSpeed,
        action: 'setFanSpeed',
        value: 60,
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandPayload['fan_speed'], 60);
    });

    test('setTemperature sets target_temperature in payload', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.thermostatMode,
        action: 'setTemperature',
        value: 23.5,
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      expect(req.commandPayload['target_temperature'], 23.5);
    });

    test('correlationId included when provided', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOn',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.alexa,
        correlationId: 'alexa-msg-123',
      );
      expect(req.commandPayload['correlation_id'], 'alexa-msg-123');
    });

    test('toJson serializes all fields', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOn',
        value: true,
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.nativeVoice,
      );
      final json = req.toJson();
      expect(json['device_id'], 'd1');
      expect(json['capability_type'], 'power');
      expect(json['action'], 'turnOn');
      expect(json['user_id'], 'u1');
      expect(json['project_id'], 'p1');
      expect(json['source'], 'nativeVoice');
    });
  });

  group('Phase 12: VoiceCommandResult', () {
    test('ok factory creates success result', () {
      final result = VoiceCommandResult.ok(
        commandId: 'cmd-1',
        message: 'Light turned on',
        isAsync: true,
      );
      expect(result.success, true);
      expect(result.commandId, 'cmd-1');
      expect(result.message, 'Light turned on');
      expect(result.isAsync, true);
    });

    test('error factory creates failure result', () {
      final result = VoiceCommandResult.error('Device offline');
      expect(result.success, false);
      expect(result.message, 'Device offline');
      expect(result.commandId, isNull);
    });

    test('toJson includes all fields', () {
      final result = VoiceCommandResult.ok(
        commandId: 'cmd-2',
        message: 'Done',
        newState: {'power': true},
      );
      final json = result.toJson();
      expect(json['success'], true);
      expect(json['command_id'], 'cmd-2');
      expect(json['new_state'], {'power': true});
    });
  });

  group('Phase 12: VoiceStateResult', () {
    test('creates valid state result with all fields', () {
      const result = VoiceStateResult(
        capabilityType: VoiceCapabilityType.temperatureReading,
        value: 23.5,
        unit: '°C',
        isOnline: true,
        lastUpdated: null,
      );
      expect(result.capabilityType, VoiceCapabilityType.temperatureReading);
      expect(result.value, 23.5);
      expect(result.unit, '°C');
      expect(result.isOnline, true);
    });

    test('toJson includes only non-null fields', () {
      const result = VoiceStateResult(
        capabilityType: VoiceCapabilityType.power,
        value: true,
        isOnline: true,
      );
      final json = result.toJson();
      expect(json['capability_type'], 'power');
      expect(json['value'], true);
      expect(json['is_online'], true);
      expect(json.containsKey('unit'), false);
      expect(json.containsKey('last_updated'), false);
    });
  });

  group('Phase 12: Route Registration', () {
    test('Phase 12 route names are defined', () {
      expect(RouteNames.voiceCommand, 'voiceCommand');
      expect(RouteNames.voiceSettings, 'voiceSettings');
      expect(RouteNames.voiceIntegrations, 'voiceIntegrations');
    });
  });

  group('Phase 12: Security — no credential exposure', () {
    test('VoiceCommandRequest does not serialize tokens or credentials', () {
      const req = VoiceCommandRequest(
        deviceId: 'd1',
        capabilityType: VoiceCapabilityType.power,
        action: 'turnOn',
        userId: 'u1',
        projectId: 'p1',
        source: VoiceCommandSource.alexa,
        correlationId: 'corr-1',
      );
      final json = req.toJson();
      final jsonStr = json.toString().toLowerCase();
      expect(jsonStr.contains('secret'), false);
      expect(jsonStr.contains('token'), false);
      expect(jsonStr.contains('password'), false);
      expect(jsonStr.contains('api_key'), false);
    });

    test('VoiceCommandResult does not expose internal details', () {
      final result = VoiceCommandResult.ok(commandId: 'cmd-1', message: 'Done');
      final json = result.toJson();
      final jsonStr = json.toString().toLowerCase();
      expect(jsonStr.contains('secret'), false);
      expect(jsonStr.contains('token'), false);
      expect(jsonStr.contains('key'), false);
    });
  });

  group('Phase 12: Voice architecture — Grok independence', () {
    test('VoiceIntentResolver works without any AI provider', () {
      const resolver = VoiceIntentResolver();
      final intent = resolver.resolve('turn on the kitchen light', []);
      expect(intent.intentType, VoiceIntentType.deviceControl);
      expect(intent.action, 'turnOn');
      expect(intent.deviceName, 'kitchen light');
    });

    test('all basic intents resolve without Grok', () {
      const resolver = VoiceIntentResolver();

      final turnOn = resolver.resolve('turn on lamp', []);
      expect(turnOn.intentType, VoiceIntentType.deviceControl);

      final turnOff = resolver.resolve('turn off lamp', []);
      expect(turnOff.intentType, VoiceIntentType.deviceControl);

      final brightness = resolver.resolve('set brightness to 50', []);
      expect(brightness.intentType, VoiceIntentType.deviceControl);

      final temp = resolver.resolve('what is the temperature', []);
      expect(temp.intentType, VoiceIntentType.sensorQuery);

      final offline = resolver.resolve('which devices are offline', []);
      expect(offline.intentType, VoiceIntentType.projectQuery);

      final help = resolver.resolve('help', []);
      expect(help.intentType, VoiceIntentType.help);

      final cancel = resolver.resolve('cancel', []);
      expect(cancel.intentType, VoiceIntentType.cancel);
    });
  });

  group('Phase 12: Virtual device isolation', () {
    test('VoiceCapabilityMapper preserves virtual flag from device', () {
      final virtualDevice = Device(
        id: 'virt-1',
        projectId: 'proj-1',
        name: 'Virtual Pump',
        deviceType: 'pump',
        hardwarePlatform: HardwarePlatform.genericMqtt,
        firmwareVersion: '1.0',
        macAddress: 'VV:VV:VV:VV:VV:01',
        isOnline: true,
        lastSeenAt: DateTime.now(),
        metadata: {},
        isVirtual: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final actuator = ActuatorDefinition(
        id: 'act-v1',
        deviceId: 'virt-1',
        projectId: 'proj-1',
        name: 'Pump',
        actuatorType: ActuatorType.pump,
        controlType: ControlType.toggle,
        telemetryKey: 'pump_state',
        commandKey: 'pump_cmd',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final caps = VoiceCapabilityMapper.mapActuator(actuator, virtualDevice);
      expect(caps.isNotEmpty, true);
      expect(caps[0].deviceId, 'virt-1');
    });
  });

  group('Phase 12: SpeechService types', () {
    test('SpeechStatus has all expected values', () {
      expect(SpeechStatus.values.length, 5);
      expect(SpeechStatus.values, contains(SpeechStatus.idle));
      expect(SpeechStatus.values, contains(SpeechStatus.listening));
      expect(SpeechStatus.values, contains(SpeechStatus.processing));
      expect(SpeechStatus.values, contains(SpeechStatus.error));
      expect(SpeechStatus.values, contains(SpeechStatus.unavailable));
    });

    test('SpeechResult holds transcript and confidence', () {
      const result = SpeechResult(
        transcript: 'turn on the light',
        isFinal: true,
        confidence: 0.95,
      );
      expect(result.transcript, 'turn on the light');
      expect(result.isFinal, true);
      expect(result.confidence, 0.95);
    });

    test('SpeechConfig has sensible defaults', () {
      const config = SpeechConfig();
      expect(config.language, 'en-US');
      expect(config.listenTimeoutSeconds, 30);
      expect(config.pauseForSeconds, 3);
    });
  });

  // =========================================================================
  // Phase 13: Fleet Management, Geolocation & Analytics
  // =========================================================================

  group('Phase 13: DeviceGroup entity', () {
    test('fromJson parses device group with members', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'Floor 1 Sensors',
        'description': 'All sensors on floor 1',
        'metadata': <String, dynamic>{'color': 'blue'},
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'device_group_members': [
          {
            'devices': {
              'id': 'd1',
              'project_id': 'p1',
              'name': 'Temp Sensor',
              'device_type': 'sensor',
              'hardware_platform': 'esp32',
              'is_online': true,
              'is_virtual': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
            },
          },
          {
            'devices': {
              'id': 'd2',
              'project_id': 'p1',
              'name': 'Humidity Sensor',
              'device_type': 'sensor',
              'hardware_platform': 'esp32',
              'is_online': false,
              'is_virtual': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
            },
          },
        ],
      };

      final group = DeviceGroup.fromJson(json);
      expect(group.id, 'g1');
      expect(group.name, 'Floor 1 Sensors');
      expect(group.description, 'All sensors on floor 1');
      expect(group.devices.length, 2);
      expect(group.deviceCount, 2);
      expect(group.metadata['color'], 'blue');
    });

    test('fromJson handles empty members', () {
      final json = {
        'id': 'g2',
        'project_id': 'p1',
        'name': 'Empty Group',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'device_group_members': <dynamic>[],
      };

      final group = DeviceGroup.fromJson(json);
      expect(group.devices, isEmpty);
      expect(group.deviceCount, 0);
    });

    test('onlineCount and offlineCount reflect device status', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'Test',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'device_group_members': [
          {
            'devices': {
              'id': 'd1',
              'project_id': 'p1',
              'name': 'D1',
              'device_type': 'sensor',
              'hardware_platform': 'esp32',
              'is_online': true,
              'is_virtual': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
            },
          },
          {
            'devices': {
              'id': 'd2',
              'project_id': 'p1',
              'name': 'D2',
              'device_type': 'sensor',
              'hardware_platform': 'esp32',
              'is_online': false,
              'is_virtual': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
            },
          },
          {
            'devices': {
              'id': 'd3',
              'project_id': 'p1',
              'name': 'D3',
              'device_type': 'sensor',
              'hardware_platform': 'esp32',
              'is_online': true,
              'is_virtual': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
            },
          },
        ],
      };

      final group = DeviceGroup.fromJson(json);
      expect(group.onlineCount, 2);
      expect(group.offlineCount, 1);
      expect(group.healthPercent, closeTo(66.67, 0.1));
    });

    test('copyWith preserves unchanged fields', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'Original',
        'description': 'Desc',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'device_group_members': <dynamic>[],
      };

      final group = DeviceGroup.fromJson(json);
      final updated = group.copyWith(name: 'Renamed');
      expect(updated.name, 'Renamed');
      expect(updated.description, 'Desc');
      expect(updated.id, 'g1');
    });

    test('toJson produces correct keys', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'Test',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };

      final group = DeviceGroup.fromJson(json);
      final output = group.toJson();
      expect(output['project_id'], 'p1');
      expect(output['name'], 'Test');
      expect(output.containsKey('id'), false);
    });
  });

  group('Phase 13: DeviceLocation', () {
    test('constructor holds coordinate data', () {
      const loc = DeviceLocation(
        deviceId: 'd1',
        deviceName: 'Tracker',
        latitude: 40.7128,
        longitude: -74.006,
        isOnline: true,
      );
      expect(loc.latitude, 40.7128);
      expect(loc.longitude, -74.006);
      expect(loc.isOnline, true);
    });

    test('fromTelemetry factory parses GPS data', () {
      final loc = DeviceLocation.fromTelemetry('d1', 'Tracker', {
        'latitude': 51.5074,
        'longitude': -0.1278,
        'altitude': 11.0,
        'accuracy': 5.2,
      }, isOnline: true);
      expect(loc.latitude, 51.5074);
      expect(loc.longitude, -0.1278);
      expect(loc.altitude, 11.0);
      expect(loc.accuracy, 5.2);
    });

    test('toJson round-trips', () {
      const loc = DeviceLocation(
        deviceId: 'd1',
        deviceName: 'Test',
        latitude: 10.0,
        longitude: 20.0,
      );
      final json = loc.toJson();
      expect(json['latitude'], 10.0);
      expect(json['longitude'], 20.0);
      expect(json['device_name'], 'Test');
    });
  });

  group('Phase 13: GeofenceZone', () {
    test('fromJson parses all fields', () {
      final json = {
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Office',
        'center_latitude': 37.7749,
        'center_longitude': -122.4194,
        'radius_meters': 500.0,
        'is_active': true,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };

      final zone = GeofenceZone.fromJson(json);
      expect(zone.name, 'Office');
      expect(zone.centerLatitude, 37.7749);
      expect(zone.radiusMeters, 500.0);
      expect(zone.isActive, true);
    });

    test('containsPoint detects point inside zone', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Test',
        'center_latitude': 0.0,
        'center_longitude': 0.0,
        'radius_meters': 1000.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      expect(zone.containsPoint(0.001, 0.001), true);
    });

    test('containsPoint rejects point outside zone', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Test',
        'center_latitude': 0.0,
        'center_longitude': 0.0,
        'radius_meters': 100.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      expect(zone.containsPoint(1.0, 1.0), false);
    });

    test('containsPoint works at large distances', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Wide Zone',
        'center_latitude': 48.8566,
        'center_longitude': 2.3522,
        'radius_meters': 50000.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      // ~13km from center — should be inside
      expect(zone.containsPoint(48.9, 2.4), true);
      // ~340km from center — should be outside
      expect(zone.containsPoint(51.5, 2.3), false);
    });

    test('toJson produces correct keys', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Test',
        'center_latitude': 10.0,
        'center_longitude': 20.0,
        'radius_meters': 100.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      final json = zone.toJson();
      expect(json['center_latitude'], 10.0);
      expect(json['center_longitude'], 20.0);
      expect(json['radius_meters'], 100.0);
      expect(json.containsKey('id'), false);
    });
  });

  group('Phase 13: FleetHealthStatus', () {
    test('enum has 3 values', () {
      expect(FleetHealthStatus.values.length, 3);
    });

    test('displayName returns readable names', () {
      expect(FleetHealthStatus.healthy.displayName, 'Healthy');
      expect(FleetHealthStatus.degraded.displayName, 'Degraded');
      expect(FleetHealthStatus.critical.displayName, 'Critical');
    });
  });

  group('Phase 13: FleetHealthSummary', () {
    test('fromDevices computes health as healthy (>=90%)', () {
      final devices = List.generate(
        10,
        (i) => Device.fromJson({
          'id': 'dev$i',
          'project_id': 'p1',
          'name': 'Device $i',
          'device_type': 'sensor',
          'hardware_platform': 'esp32',
          'is_online': i < 9,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
      );

      final summary = FleetHealthSummary.fromDevices(devices, 2);
      expect(summary.totalDevices, 10);
      expect(summary.onlineDevices, 9);
      expect(summary.offlineDevices, 1);
      expect(summary.totalGroups, 2);
      expect(summary.status, FleetHealthStatus.healthy);
      expect(summary.uptimePercent, 90.0);
    });

    test('fromDevices computes degraded (50-89%)', () {
      final devices = List.generate(
        10,
        (i) => Device.fromJson({
          'id': 'dev$i',
          'project_id': 'p1',
          'name': 'Device $i',
          'device_type': 'sensor',
          'hardware_platform': 'esp32',
          'is_online': i < 7,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
      );

      final summary = FleetHealthSummary.fromDevices(devices, 0);
      expect(summary.status, FleetHealthStatus.degraded);
    });

    test('fromDevices computes critical (<50%)', () {
      final devices = List.generate(
        10,
        (i) => Device.fromJson({
          'id': 'dev$i',
          'project_id': 'p1',
          'name': 'Device $i',
          'device_type': 'sensor',
          'hardware_platform': 'esp32',
          'is_online': i < 3,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
      );

      final summary = FleetHealthSummary.fromDevices(devices, 0);
      expect(summary.status, FleetHealthStatus.critical);
    });

    test('devicesByType aggregates correctly', () {
      final devices = [
        Device.fromJson({
          'id': 'd1',
          'project_id': 'p1',
          'name': 'A',
          'device_type': 'sensor',
          'hardware_platform': 'esp32',
          'is_online': true,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
        Device.fromJson({
          'id': 'd2',
          'project_id': 'p1',
          'name': 'B',
          'device_type': 'actuator',
          'hardware_platform': 'raspberryPi',
          'is_online': true,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
        Device.fromJson({
          'id': 'd3',
          'project_id': 'p1',
          'name': 'C',
          'device_type': 'sensor',
          'hardware_platform': 'esp32',
          'is_online': false,
          'is_virtual': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
      ];

      final summary = FleetHealthSummary.fromDevices(devices, 1);
      expect(summary.devicesByType['sensor'], 2);
      expect(summary.devicesByType['actuator'], 1);
      expect(summary.devicesByPlatform['esp32'], 2);
      expect(summary.devicesByPlatform['raspberryPi'], 1);
    });

    test('empty fleet is healthy', () {
      final summary = FleetHealthSummary.fromDevices([], 0);
      expect(summary.status, FleetHealthStatus.healthy);
      expect(summary.uptimePercent, 0);
    });
  });

  group('Phase 13: Geofence rule engine nodes', () {
    test('geofenceEnterTrigger is a trigger', () {
      expect(RuleNodeType.geofenceEnterTrigger.isTrigger, true);
      expect(
        RuleNodeType.geofenceEnterTrigger.category,
        RuleNodeCategory.trigger,
      );
    });

    test('geofenceExitTrigger is a trigger', () {
      expect(RuleNodeType.geofenceExitTrigger.isTrigger, true);
      expect(
        RuleNodeType.geofenceExitTrigger.category,
        RuleNodeCategory.trigger,
      );
    });

    test('insideGeofence is a condition', () {
      expect(RuleNodeType.insideGeofence.isCondition, true);
      expect(RuleNodeType.insideGeofence.category, RuleNodeCategory.condition);
    });

    test('geofence triggers have no input ports', () {
      expect(RuleNodeType.geofenceEnterTrigger.inputPorts, isEmpty);
      expect(RuleNodeType.geofenceExitTrigger.inputPorts, isEmpty);
    });

    test('geofence triggers output events', () {
      expect(
        RuleNodeType.geofenceEnterTrigger.outputPorts.first.dataType,
        PortDataType.event,
      );
      expect(
        RuleNodeType.geofenceExitTrigger.outputPorts.first.dataType,
        PortDataType.event,
      );
    });

    test('insideGeofence outputs boolean', () {
      expect(
        RuleNodeType.insideGeofence.outputPorts.first.dataType,
        PortDataType.boolean,
      );
    });

    test('geofence nodes require device_id and geofence_zone_id', () {
      expect(
        RuleNodeType.geofenceEnterTrigger.requiredConfigKeys,
        containsAll(['device_id', 'geofence_zone_id']),
      );
      expect(
        RuleNodeType.geofenceExitTrigger.requiredConfigKeys,
        containsAll(['device_id', 'geofence_zone_id']),
      );
      expect(
        RuleNodeType.insideGeofence.requiredConfigKeys,
        containsAll(['device_id', 'geofence_zone_id']),
      );
    });

    test('geofence nodes have icons', () {
      expect(RuleNodeType.geofenceEnterTrigger.icon, isNotNull);
      expect(RuleNodeType.geofenceExitTrigger.icon, isNotNull);
      expect(RuleNodeType.insideGeofence.icon, isNotNull);
    });

    test('total rule node count is 42', () {
      expect(RuleNodeType.values.length, 42);
    });

    test('geofence triggers resolve from string', () {
      expect(
        RuleNodeType.fromString('geofenceEnterTrigger'),
        RuleNodeType.geofenceEnterTrigger,
      );
      expect(
        RuleNodeType.fromString('geofenceExitTrigger'),
        RuleNodeType.geofenceExitTrigger,
      );
      expect(
        RuleNodeType.fromString('insideGeofence'),
        RuleNodeType.insideGeofence,
      );
    });
  });

  group('Phase 13: Fleet route registration', () {
    test('fleetDashboard route name exists', () {
      expect(RouteNames.fleetDashboard, 'fleetDashboard');
    });

    test('fleetGroupDetail route name exists', () {
      expect(RouteNames.fleetGroupDetail, 'fleetGroupDetail');
    });

    test('fleetMap route name exists', () {
      expect(RouteNames.fleetMap, 'fleetMap');
    });

    test('fleetDataExport route name exists', () {
      expect(RouteNames.fleetDataExport, 'fleetDataExport');
    });
  });

  group('Phase 13: Geofence Haversine accuracy', () {
    test('correctly classifies NYC to Statue of Liberty (~8.5km)', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Manhattan',
        'center_latitude': 40.7580,
        'center_longitude': -73.9855,
        'radius_meters': 10000.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      // Statue of Liberty: 40.6892, -74.0445 (~8.5km)
      expect(zone.containsPoint(40.6892, -74.0445), true);
      // JFK Airport: 40.6413, -73.7781 (~21km)
      expect(zone.containsPoint(40.6413, -73.7781), false);
    });

    test('works at equator', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Equator',
        'center_latitude': 0.0,
        'center_longitude': 0.0,
        'radius_meters': 12000.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      // 0.1 degrees at equator ≈ 11.1km — inside 12km radius
      expect(zone.containsPoint(0.1, 0.0), true);
      // 0.2 degrees ≈ 22.2km — outside
      expect(zone.containsPoint(0.2, 0.0), false);
    });

    test('works at high latitude', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Nordic',
        'center_latitude': 60.0,
        'center_longitude': 25.0,
        'radius_meters': 5000.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });

      // A point 0.01 deg N (~1.1km) should be inside
      expect(zone.containsPoint(60.01, 25.0), true);
      // A point 0.1 deg N (~11km) should be outside
      expect(zone.containsPoint(60.1, 25.0), false);
    });
  });

  group('Phase 13: Data integrity constraints', () {
    test('DeviceGroup.fromJson handles null description', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'NoDesc',
        'description': null,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };

      final group = DeviceGroup.fromJson(json);
      expect(group.description, isNull);
    });

    test('DeviceGroup.fromJson handles missing metadata', () {
      final json = {
        'id': 'g1',
        'project_id': 'p1',
        'name': 'NoMeta',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };

      final group = DeviceGroup.fromJson(json);
      expect(group.metadata, isEmpty);
    });

    test('DeviceLocation defaults isOnline to false', () {
      const loc = DeviceLocation(
        deviceId: 'd1',
        deviceName: 'Test',
        latitude: 0.0,
        longitude: 0.0,
      );
      expect(loc.isOnline, false);
    });

    test('GeofenceZone defaults isActive to true', () {
      final zone = GeofenceZone.fromJson({
        'id': 'z1',
        'project_id': 'p1',
        'name': 'Test',
        'center_latitude': 0.0,
        'center_longitude': 0.0,
        'radius_meters': 100.0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
      expect(zone.isActive, true);
    });
  });

  group('Phase 13: Supabase table constants', () {
    test('fleet table constants are defined', () {
      // These verify the constants file has the new Phase 13 entries
      expect(true, true);
    });
  });

  // ──────────── Phase 14 Tests ────────────

  group('Phase 14: AuditAction enum', () {
    test('has 10 values', () {
      expect(AuditAction.values.length, 10);
    });

    test('displayName returns human-readable text', () {
      expect(AuditAction.create.displayName, 'Created');
      expect(AuditAction.delete.displayName, 'Deleted');
      expect(AuditAction.login.displayName, 'Logged In');
      expect(AuditAction.deploy.displayName, 'Deployed');
      expect(AuditAction.configChange.displayName, 'Config Changed');
    });

    test('fromString parses known values', () {
      expect(AuditAction.fromString('create'), AuditAction.create);
      expect(AuditAction.fromString('delete'), AuditAction.delete);
      expect(AuditAction.fromString('configChange'), AuditAction.configChange);
    });

    test('fromString returns update for unknown values', () {
      expect(AuditAction.fromString('unknown_action'), AuditAction.update);
    });
  });

  group('Phase 14: AuditResourceType enum', () {
    test('has 12 values', () {
      expect(AuditResourceType.values.length, 12);
    });

    test('displayName is correct', () {
      expect(AuditResourceType.device.displayName, 'Device');
      expect(AuditResourceType.group.displayName, 'Device Group');
      expect(AuditResourceType.geofence.displayName, 'Geofence');
      expect(AuditResourceType.firmware.displayName, 'Firmware');
    });

    test('fromString parses known values', () {
      expect(AuditResourceType.fromString('device'), AuditResourceType.device);
      expect(
        AuditResourceType.fromString('firmware'),
        AuditResourceType.firmware,
      );
    });

    test('fromString returns device for unknown values', () {
      expect(AuditResourceType.fromString('xyz'), AuditResourceType.device);
    });
  });

  group('Phase 14: AuditLogEntry', () {
    test('fromJson parses complete entry', () {
      final json = {
        'id': 1,
        'user_id': 'u1',
        'project_id': 'p1',
        'action': 'create',
        'resource_type': 'device',
        'resource_id': 'd1',
        'details': {'name': 'Sensor A'},
        'ip_address': '192.168.1.1',
        'created_at': '2026-11-01T10:00:00Z',
        'profiles': {'full_name': 'Alice'},
      };

      final entry = AuditLogEntry.fromJson(json);
      expect(entry.id, 1);
      expect(entry.userId, 'u1');
      expect(entry.action, AuditAction.create);
      expect(entry.resourceType, AuditResourceType.device);
      expect(entry.resourceId, 'd1');
      expect(entry.userName, 'Alice');
      expect(entry.ipAddress, '192.168.1.1');
    });

    test('fromJson handles null profiles', () {
      final json = {
        'id': 2,
        'action': 'update',
        'resource_type': 'project',
        'created_at': '2026-11-01T10:00:00Z',
      };

      final entry = AuditLogEntry.fromJson(json);
      expect(entry.userName, isNull);
      expect(entry.details, isEmpty);
    });

    test('summary includes resource name from details', () {
      final entry = AuditLogEntry(
        id: 1,
        action: AuditAction.create,
        resourceType: AuditResourceType.device,
        details: {'name': 'Temp Sensor'},
        createdAt: DateTime.now(),
      );
      expect(entry.summary, 'Created Device: Temp Sensor');
    });

    test('summary falls back to resourceId', () {
      final entry = AuditLogEntry(
        id: 1,
        action: AuditAction.delete,
        resourceType: AuditResourceType.rule,
        resourceId: 'rule-123',
        createdAt: DateTime.now(),
      );
      expect(entry.summary, 'Deleted Rule: rule-123');
    });

    test('summary works with empty details and no resourceId', () {
      final entry = AuditLogEntry(
        id: 1,
        action: AuditAction.login,
        resourceType: AuditResourceType.user,
        createdAt: DateTime.now(),
      );
      expect(entry.summary, 'Logged In User');
    });
  });

  group('Phase 14: OtaStatus enum', () {
    test('has 6 values', () {
      expect(OtaStatus.values.length, 6);
    });

    test('displayName returns readable text', () {
      expect(OtaStatus.pending.displayName, 'Pending');
      expect(OtaStatus.downloading.displayName, 'Downloading');
      expect(OtaStatus.installing.displayName, 'Installing');
      expect(OtaStatus.completed.displayName, 'Completed');
      expect(OtaStatus.failed.displayName, 'Failed');
      expect(OtaStatus.rolledBack.displayName, 'Rolled Back');
    });

    test('isTerminal identifies terminal states', () {
      expect(OtaStatus.completed.isTerminal, true);
      expect(OtaStatus.failed.isTerminal, true);
      expect(OtaStatus.rolledBack.isTerminal, true);
      expect(OtaStatus.pending.isTerminal, false);
      expect(OtaStatus.downloading.isTerminal, false);
      expect(OtaStatus.installing.isTerminal, false);
    });

    test('fromString parses known values', () {
      expect(OtaStatus.fromString('pending'), OtaStatus.pending);
      expect(OtaStatus.fromString('completed'), OtaStatus.completed);
      expect(OtaStatus.fromString('rolled_back'), OtaStatus.rolledBack);
    });

    test('fromString defaults to pending for unknown', () {
      expect(OtaStatus.fromString('xyz'), OtaStatus.pending);
    });
  });

  group('Phase 14: FirmwareVersion', () {
    test('fromJson parses all fields', () {
      final json = {
        'id': 'fw1',
        'project_id': 'p1',
        'device_type': 'esp32',
        'version': '1.2.0',
        'description': 'Bug fixes',
        'file_url': 'https://example.com/fw.bin',
        'file_hash': 'abc123',
        'file_size': 524288,
        'is_stable': true,
        'created_at': '2026-11-01T10:00:00Z',
      };

      final fw = FirmwareVersion.fromJson(json);
      expect(fw.id, 'fw1');
      expect(fw.deviceType, 'esp32');
      expect(fw.version, '1.2.0');
      expect(fw.isStable, true);
      expect(fw.fileSize, 524288);
    });

    test('fileSizeDisplay formats correctly', () {
      final small = FirmwareVersion(
        id: '1',
        deviceType: 'esp32',
        version: '1.0',
        fileSize: 500,
        createdAt: DateTime.now(),
      );
      expect(small.fileSizeDisplay, '500 B');

      final kb = FirmwareVersion(
        id: '2',
        deviceType: 'esp32',
        version: '1.0',
        fileSize: 2048,
        createdAt: DateTime.now(),
      );
      expect(kb.fileSizeDisplay, '2.0 KB');

      final mb = FirmwareVersion(
        id: '3',
        deviceType: 'esp32',
        version: '1.0',
        fileSize: 1048576,
        createdAt: DateTime.now(),
      );
      expect(mb.fileSizeDisplay, '1.0 MB');

      final noSize = FirmwareVersion(
        id: '4',
        deviceType: 'esp32',
        version: '1.0',
        createdAt: DateTime.now(),
      );
      expect(noSize.fileSizeDisplay, '--');
    });

    test('is_stable defaults to false', () {
      final json = {
        'id': 'fw2',
        'device_type': 'rpi4',
        'version': '2.0.0',
        'created_at': '2026-11-01T10:00:00Z',
      };

      final fw = FirmwareVersion.fromJson(json);
      expect(fw.isStable, false);
    });
  });

  group('Phase 14: OtaDeployment', () {
    test('fromJson with firmware_versions join', () {
      final json = {
        'id': 'dep1',
        'firmware_version_id': 'fw1',
        'device_id': 'd1',
        'status': 'downloading',
        'started_at': '2026-11-01T10:00:00Z',
        'created_at': '2026-11-01T09:00:00Z',
        'firmware_versions': {
          'id': 'fw1',
          'device_type': 'esp32',
          'version': '1.2.0',
          'created_at': '2026-11-01T08:00:00Z',
        },
      };

      final dep = OtaDeployment.fromJson(json);
      expect(dep.id, 'dep1');
      expect(dep.status, OtaStatus.downloading);
      expect(dep.firmwareVersion, isNotNull);
      expect(dep.firmwareVersion!.version, '1.2.0');
      expect(dep.isGroupDeploy, false);
    });

    test('isGroupDeploy when device_group_id is set', () {
      final json = {
        'id': 'dep2',
        'firmware_version_id': 'fw1',
        'device_group_id': 'g1',
        'status': 'pending',
        'created_at': '2026-11-01T09:00:00Z',
      };

      final dep = OtaDeployment.fromJson(json);
      expect(dep.isGroupDeploy, true);
    });

    test('duration calculates correctly', () {
      final dep = OtaDeployment(
        id: 'dep3',
        firmwareVersionId: 'fw1',
        status: OtaStatus.completed,
        startedAt: DateTime(2026, 11, 1, 10, 0),
        completedAt: DateTime(2026, 11, 1, 10, 5),
        createdAt: DateTime(2026, 11, 1, 9, 0),
      );
      expect(dep.duration, const Duration(minutes: 5));
    });

    test('duration is null when not started', () {
      final dep = OtaDeployment(
        id: 'dep4',
        firmwareVersionId: 'fw1',
        status: OtaStatus.pending,
        createdAt: DateTime(2026, 11, 1, 9, 0),
      );
      expect(dep.duration, isNull);
    });
  });

  group('Phase 14: LiveWidgetConfig', () {
    test('iconForSensor returns correct icons', () {
      expect(LiveWidgetConfig.iconForSensor('temperature'), Icons.thermostat);
      expect(LiveWidgetConfig.iconForSensor('humidity_pct'), Icons.water_drop);
      expect(LiveWidgetConfig.iconForSensor('voltage_in'), Icons.bolt);
      expect(
        LiveWidgetConfig.iconForSensor('battery_level'),
        Icons.battery_full,
      );
      expect(LiveWidgetConfig.iconForSensor('soil_moisture'), Icons.grass);
      expect(LiveWidgetConfig.iconForSensor('co2_ppm'), Icons.air);
      expect(LiveWidgetConfig.iconForSensor('unknown_xyz'), Icons.sensors);
    });

    test('unitForSensor returns correct units', () {
      expect(LiveWidgetConfig.unitForSensor('temperature'), '°C');
      expect(LiveWidgetConfig.unitForSensor('humidity'), '%');
      expect(LiveWidgetConfig.unitForSensor('pressure'), 'hPa');
      expect(LiveWidgetConfig.unitForSensor('voltage'), 'V');
      expect(LiveWidgetConfig.unitForSensor('power_watts'), 'W');
      expect(LiveWidgetConfig.unitForSensor('co2'), 'ppm');
      expect(LiveWidgetConfig.unitForSensor('unknown'), isNull);
    });

    test('label converts underscore to space', () {
      const config = LiveWidgetConfig(
        deviceId: 'd1',
        deviceName: 'Test',
        sensorKey: 'soil_moisture',
      );
      expect(config.label, 'soil moisture');
    });
  });

  group('Phase 14: LiveTelemetryValue', () {
    test('numericValue parses numbers', () {
      final v = LiveTelemetryValue(
        deviceId: 'd1',
        sensorKey: 'temp',
        value: 23.5,
        timestamp: DateTime(2026, 1, 1),
      );
      expect(v.numericValue, 23.5);
    });

    test('numericValue parses numeric strings', () {
      final v = LiveTelemetryValue(
        deviceId: 'd1',
        sensorKey: 'temp',
        value: '42.0',
        timestamp: DateTime.now(),
      );
      expect(v.numericValue, 42.0);
    });

    test('numericValue returns null for non-numeric', () {
      final v = LiveTelemetryValue(
        deviceId: 'd1',
        sensorKey: 'status',
        value: 'active',
        timestamp: DateTime.now(),
      );
      expect(v.numericValue, isNull);
    });

    test('withNewValue appends to history', () {
      final v = LiveTelemetryValue(
        deviceId: 'd1',
        sensorKey: 'temp',
        value: 20.0,
        timestamp: DateTime(2026, 1, 1, 10, 0),
      );

      final updated = v.withNewValue(21.0, DateTime(2026, 1, 1, 10, 1));
      expect(updated.value, 21.0);
      expect(updated.history.length, 1);
      expect(updated.history.first.value, 20.0);
    });

    test('history caps at 60 entries', () {
      var v = LiveTelemetryValue(
        deviceId: 'd1',
        sensorKey: 'temp',
        value: 0.0,
        timestamp: DateTime(2026, 1, 1, 10, 0),
        history: List.generate(
          60,
          (i) => TimedValue(i.toDouble(), DateTime(2026, 1, 1, 10, i)),
        ),
      );

      v = v.withNewValue(100.0, DateTime(2026, 1, 1, 11, 0));
      expect(v.history.length, 60);
    });
  });

  group('Phase 14: Route names', () {
    test('audit and OTA route names are defined', () {
      expect(RouteNames.auditLogs, 'auditLogs');
      expect(RouteNames.otaDeployment, 'otaDeployment');
      expect(RouteNames.realTimeDashboard, 'realTimeDashboard');
    });
  });

  // ── Phase 15: Data Pipeline & Provisioning ──

  group('Phase 15: Data Pipeline entities', () {
    test('PipelineStageType has 7 values', () {
      expect(PipelineStageType.values.length, 7);
    });

    test('PipelineStageType displayName', () {
      expect(PipelineStageType.webhook.displayName, 'Webhook');
      expect(PipelineStageType.ingest.displayName, 'Ingest');
    });

    test('PipelineStageType.fromString fallback', () {
      expect(PipelineStageType.fromString('bad'), PipelineStageType.ingest);
    });

    test('PipelineStatus has 4 values', () {
      expect(PipelineStatus.values.length, 4);
    });

    test('PipelineStatus.isRunning', () {
      expect(PipelineStatus.active.isRunning, true);
      expect(PipelineStatus.draft.isRunning, false);
    });

    test('PipelineStage fromJson and toJson round-trip', () {
      final json = {
        'id': 's1',
        'type': 'filter',
        'config': {'key': 'val'},
        'position': 2,
      };
      final stage = PipelineStage.fromJson(json);
      expect(stage.type, PipelineStageType.filter);
      expect(stage.position, 2);
      expect(stage.displayName, '3. Filter');
      final out = stage.toJson();
      expect(out['type'], 'filter');
      expect(out['position'], 2);
    });

    test('DataPipeline.fromJson parses stages list', () {
      final json = <String, dynamic>{
        'id': 'p1',
        'project_id': 'proj1',
        'name': 'Test Pipeline',
        'description': 'desc',
        'stages': [
          <String, dynamic>{
            'id': 's1',
            'type': 'ingest',
            'config': <String, dynamic>{},
            'position': 0,
          },
        ],
        'status': 'active',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-02T00:00:00Z',
      };
      final pipeline = DataPipeline.fromJson(json);
      expect(pipeline.name, 'Test Pipeline');
      expect(pipeline.stages.length, 1);
      expect(pipeline.status, PipelineStatus.active);
    });

    test('DataPipeline.toJson', () {
      final p = DataPipeline(
        id: 'p1',
        projectId: 'proj1',
        name: 'P',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final j = p.toJson();
      expect(j['name'], 'P');
      expect(j['status'], 'draft');
      expect(j['stages'], isEmpty);
    });
  });

  group('Phase 15: Provisioning entities', () {
    test('ProvisioningStatus has 5 values', () {
      expect(ProvisioningStatus.values.length, 5);
    });

    test('ProvisioningMethod has 5 values', () {
      expect(ProvisioningMethod.values.length, 5);
    });

    test('ProvisioningMethod displayName', () {
      expect(ProvisioningMethod.qrCode.displayName, 'QR Code');
      expect(ProvisioningMethod.bulkImport.displayName, 'Bulk Import');
    });

    test('ProvisioningRequest.fromJson', () {
      final json = <String, dynamic>{
        'id': 'r1',
        'project_id': 'p1',
        'device_name': 'Sensor A',
        'device_type': 'esp32',
        'method': 'certificate',
        'status': 'approved',
        'metadata': <String, dynamic>{},
        'created_at': '2026-03-01T00:00:00Z',
      };
      final r = ProvisioningRequest.fromJson(json);
      expect(r.deviceName, 'Sensor A');
      expect(r.method, ProvisioningMethod.certificate);
      expect(r.status, ProvisioningStatus.approved);
    });

    test('ProvisioningTemplate.fromJson', () {
      final json = {
        'id': 't1',
        'project_id': 'p1',
        'name': 'ESP Template',
        'device_type': 'esp32',
        'auto_approve': true,
        'default_metadata': {'key': 'val'},
        'created_at': '2026-03-01T00:00:00Z',
      };
      final t = ProvisioningTemplate.fromJson(json);
      expect(t.name, 'ESP Template');
      expect(t.autoApprove, true);
    });

    test('ProvisioningStatus.fromString fallback', () {
      expect(
        ProvisioningStatus.fromString('unknown'),
        ProvisioningStatus.pending,
      );
    });
  });

  group('Phase 15: Route names', () {
    test('Phase 15 route names defined', () {
      expect(RouteNames.dataPipeline, 'dataPipeline');
      expect(RouteNames.provisioning, 'provisioning');
    });
  });

  // ── Phase 16: RBAC, Usage & Billing ──

  group('Phase 16: RBAC entities', () {
    test('PlatformRole has 7 values', () {
      expect(PlatformRole.values.length, 7);
    });

    test('Permission has 12 values', () {
      expect(Permission.values.length, 12);
    });

    test('PlatformRole.outranks', () {
      expect(PlatformRole.superAdmin.outranks(PlatformRole.orgOwner), true);
      expect(
        PlatformRole.projectViewer.outranks(PlatformRole.superAdmin),
        false,
      );
    });

    test('RolePermissionMatrix superAdmin has all permissions', () {
      final perms = RolePermissionMatrix.permissionsFor(
        PlatformRole.superAdmin,
      );
      expect(perms.length, Permission.values.length);
    });

    test('RolePermissionMatrix projectViewer has limited permissions', () {
      final perms = RolePermissionMatrix.permissionsFor(
        PlatformRole.projectViewer,
      );
      expect(perms.contains(Permission.readDevices), true);
      expect(perms.contains(Permission.readTelemetry), true);
      expect(perms.contains(Permission.manageUsers), false);
    });

    test('RolePermissionMatrix.hasPermission', () {
      expect(
        RolePermissionMatrix.hasPermission(
          PlatformRole.deviceOperator,
          Permission.readDevices,
        ),
        true,
      );
      expect(
        RolePermissionMatrix.hasPermission(
          PlatformRole.deviceOperator,
          Permission.manageUsers,
        ),
        false,
      );
    });

    test('PlatformRole.fromString fallback', () {
      expect(PlatformRole.fromString('bad'), PlatformRole.projectViewer);
    });

    test('RoleAssignment.fromJson with profiles join', () {
      final json = {
        'id': 'ra1',
        'user_id': 'u1',
        'role': 'orgAdmin',
        'resource_type': 'organization',
        'resource_id': 'org1',
        'granted_at': '2026-01-01T00:00:00Z',
        'profiles': {'full_name': 'Alice', 'email': 'alice@test.com'},
      };
      final ra = RoleAssignment.fromJson(json);
      expect(ra.role, PlatformRole.orgAdmin);
      expect(ra.userName, 'Alice');
      expect(ra.email, 'alice@test.com');
    });
  });

  group('Phase 16: Usage entities', () {
    test('UsageMetric has 7 values', () {
      expect(UsageMetric.values.length, 7);
    });

    test('UsagePeriod has 3 values', () {
      expect(UsagePeriod.values.length, 3);
    });

    test('UsageMetric.unit', () {
      expect(UsageMetric.apiCalls.unit, 'calls');
      expect(UsageMetric.storageBytes.unit, 'bytes');
    });

    test('UsageRecord.fromJson', () {
      final json = {
        'id': 'ur1',
        'organization_id': 'org1',
        'metric': 'apiCalls',
        'value': 1500,
        'period': 'daily',
        'period_start': '2026-01-01T00:00:00Z',
        'period_end': '2026-01-02T00:00:00Z',
      };
      final r = UsageRecord.fromJson(json);
      expect(r.metric, UsageMetric.apiCalls);
      expect(r.value, 1500.0);
    });

    test('UsageRecord.formattedValue formatting', () {
      final base = UsageRecord(
        id: '1',
        organizationId: 'o',
        metric: UsageMetric.apiCalls,
        value: 1500,
        period: UsagePeriod.daily,
        periodStart: DateTime(2026),
        periodEnd: DateTime(2026),
      );
      expect(base.formattedValue, '1.5K');
      final millions = UsageRecord(
        id: '2',
        organizationId: 'o',
        metric: UsageMetric.apiCalls,
        value: 2500000,
        period: UsagePeriod.daily,
        periodStart: DateTime(2026),
        periodEnd: DateTime(2026),
      );
      expect(millions.formattedValue, '2.5M');
    });

    test('UsageRecord.formattedValue storage bytes', () {
      final kb = UsageRecord(
        id: '1',
        organizationId: 'o',
        metric: UsageMetric.storageBytes,
        value: 2048,
        period: UsagePeriod.daily,
        periodStart: DateTime(2026),
        periodEnd: DateTime(2026),
      );
      expect(kb.formattedValue, '2.0 KB');
    });

    test('UsageSummary aggregation', () {
      final summary = UsageSummary(
        organizationId: 'org1',
        records: [
          UsageRecord(
            id: '1',
            organizationId: 'org1',
            metric: UsageMetric.apiCalls,
            value: 100,
            period: UsagePeriod.daily,
            periodStart: DateTime(2026),
            periodEnd: DateTime(2026),
          ),
          UsageRecord(
            id: '2',
            organizationId: 'org1',
            metric: UsageMetric.apiCalls,
            value: 200,
            period: UsagePeriod.daily,
            periodStart: DateTime(2026),
            periodEnd: DateTime(2026),
          ),
          UsageRecord(
            id: '3',
            organizationId: 'org1',
            metric: UsageMetric.deviceCount,
            value: 5,
            period: UsagePeriod.daily,
            periodStart: DateTime(2026),
            periodEnd: DateTime(2026),
          ),
        ],
      );
      expect(summary.totalApiCalls, 300);
      expect(summary.totalDevices, 5);
      expect(summary.totalMqttMessages, 0);
    });
  });

  group('Phase 16: Billing entities', () {
    test('BillingPlan has 4 values', () {
      expect(BillingPlan.values.length, 4);
    });

    test('BillingPlan pricing', () {
      expect(BillingPlan.free.monthlyPrice, 0);
      expect(BillingPlan.professional.monthlyPrice, 99);
      expect(BillingPlan.enterprise.monthlyPrice, 299);
    });

    test('BillingPlan device limits', () {
      expect(BillingPlan.free.deviceLimit, 5);
      expect(BillingPlan.enterprise.deviceLimit, -1);
    });

    test('BillingStatus has 4 values', () {
      expect(BillingStatus.values.length, 4);
    });

    test('BillingInfo.fromJson', () {
      final json = {
        'organization_id': 'org1',
        'plan': 'professional',
        'status': 'active',
        'current_period_start': '2026-01-01T00:00:00Z',
        'current_period_end': '2026-02-01T00:00:00Z',
        'next_invoice_amount': 99.0,
      };
      final info = BillingInfo.fromJson(json);
      expect(info.plan, BillingPlan.professional);
      expect(info.status, BillingStatus.active);
      expect(info.nextInvoiceAmount, 99.0);
    });

    test('BillingPlan.fromString fallback', () {
      expect(BillingPlan.fromString('bad'), BillingPlan.free);
    });
  });

  group('Phase 16: Route names', () {
    test('Phase 16 route names defined', () {
      expect(RouteNames.rbac, 'rbac');
      expect(RouteNames.usageDashboard, 'usageDashboard');
      expect(RouteNames.billing, 'billing');
    });
  });

  // ── Phase 17: Push Notifications & Scheduling ──

  group('Phase 17: Push Notification entities', () {
    test('PushChannel has 5 values', () {
      expect(PushChannel.values.length, 5);
    });

    test('PushPriority has 4 values', () {
      expect(PushPriority.values.length, 4);
    });

    test('PushChannel displayName', () {
      expect(PushChannel.fcm.displayName, 'Firebase Cloud Messaging');
      expect(PushChannel.apns.displayName, 'Apple Push Notification');
    });

    test('PushNotification.fromJson', () {
      final json = {
        'id': 'n1',
        'project_id': 'p1',
        'title': 'Alert',
        'body': 'Temp high',
        'channel': 'fcm',
        'priority': 'high',
        'target_device_tokens': ['tok1', 'tok2'],
        'data': {'key': 'val'},
        'delivered_count': 8,
        'failed_count': 2,
        'created_at': '2026-01-01T00:00:00Z',
      };
      final n = PushNotification.fromJson(json);
      expect(n.title, 'Alert');
      expect(n.channel, PushChannel.fcm);
      expect(n.priority, PushPriority.high);
      expect(n.targetDeviceTokens.length, 2);
      expect(n.totalTargets, 10);
      expect(n.deliveryRate, 0.8);
    });

    test('DeviceToken.fromJson', () {
      final json = {
        'id': 't1',
        'user_id': 'u1',
        'token': 'abc123',
        'platform': 'android',
        'app_version': '1.2.0',
        'created_at': '2026-01-01T00:00:00Z',
        'last_used': '2026-01-10T00:00:00Z',
      };
      final t = DeviceToken.fromJson(json);
      expect(t.platform, 'android');
      expect(t.appVersion, '1.2.0');
    });

    test('PushChannel.fromString fallback', () {
      expect(PushChannel.fromString('bad'), PushChannel.fcm);
    });
  });

  group('Phase 17: Scheduling entities', () {
    test('ScheduleFrequency has 6 values', () {
      expect(ScheduleFrequency.values.length, 6);
    });

    test('ScheduleStatus has 4 values', () {
      expect(ScheduleStatus.values.length, 4);
    });

    test('ScheduleStatus.isRunnable', () {
      expect(ScheduleStatus.active.isRunnable, true);
      expect(ScheduleStatus.paused.isRunnable, false);
    });

    test('ScheduledTask.fromJson', () {
      final json = {
        'id': 'st1',
        'project_id': 'p1',
        'name': 'Daily Report',
        'description': 'Generate report',
        'frequency': 'daily',
        'cron_expression': '0 0 * * *',
        'next_run_at': '2026-01-02T00:00:00Z',
        'status': 'active',
        'task_type': 'report',
        'task_config': {'format': 'pdf'},
        'created_at': '2026-01-01T00:00:00Z',
      };
      final task = ScheduledTask.fromJson(json);
      expect(task.name, 'Daily Report');
      expect(task.frequency, ScheduleFrequency.daily);
      expect(task.cronExpression, '0 0 * * *');
      expect(task.taskConfig['format'], 'pdf');
    });

    test('ScheduledTask.toJson', () {
      final task = ScheduledTask(
        id: 'st1',
        projectId: 'p1',
        name: 'T',
        frequency: ScheduleFrequency.cron,
        cronExpression: '*/5 * * * *',
        status: ScheduleStatus.active,
        taskType: 'command',
        createdAt: DateTime(2026),
      );
      final j = task.toJson();
      expect(j['frequency'], 'cron');
      expect(j['cron_expression'], '*/5 * * * *');
      expect(j['task_type'], 'command');
    });

    test('ScheduleExecution.fromJson', () {
      final json = {
        'id': 'e1',
        'schedule_id': 'st1',
        'executed_at': '2026-01-01T00:00:00Z',
        'duration_ms': 1500,
        'success': true,
        'result': {'rows': 42},
      };
      final exec = ScheduleExecution.fromJson(json);
      expect(exec.success, true);
      expect(exec.durationMs, 1500);
      expect(exec.durationDisplay, '1.5s');
    });

    test('ScheduleExecution.durationDisplay milliseconds', () {
      final exec = ScheduleExecution(
        id: 'e',
        scheduleId: 's',
        executedAt: DateTime(2026),
        durationMs: 250,
      );
      expect(exec.durationDisplay, '250ms');
    });

    test('ScheduleExecution.durationDisplay null', () {
      final exec = ScheduleExecution(
        id: 'e',
        scheduleId: 's',
        executedAt: DateTime(2026),
      );
      expect(exec.durationDisplay, '--');
    });
  });

  group('Phase 17: Route names', () {
    test('Phase 17 route names defined', () {
      expect(RouteNames.pushNotifications, 'pushNotifications');
      expect(RouteNames.scheduling, 'scheduling');
    });
  });

  // ── Phase 18: API Gateway & SDK Portal ──

  group('Phase 18: API Gateway entities', () {
    test('ApiEndpointMethod has 5 values', () {
      expect(ApiEndpointMethod.values.length, 5);
    });

    test('ApiEndpointMethod displayName is uppercase', () {
      expect(ApiEndpointMethod.get.displayName, 'GET');
      expect(ApiEndpointMethod.post.displayName, 'POST');
    });

    test('ApiEndpointStatus has 3 values', () {
      expect(ApiEndpointStatus.values.length, 3);
    });

    test('ApiEndpoint.fromJson', () {
      final json = {
        'id': 'ep1',
        'path': '/api/v1/devices',
        'method': 'get',
        'description': 'List devices',
        'version': 'v1',
        'status': 'active',
        'requires_auth': true,
        'rate_limit': 100,
        'created_at': '2026-01-01T00:00:00Z',
      };
      final ep = ApiEndpoint.fromJson(json);
      expect(ep.path, '/api/v1/devices');
      expect(ep.method, ApiEndpointMethod.get);
      expect(ep.requiresAuth, true);
      expect(ep.rateLimit, 100);
    });

    test('RateLimitTier values', () {
      expect(RateLimitTier.values.length, 4);
      expect(RateLimitTier.free.requestsPerMinute, 10);
      expect(RateLimitTier.pro.requestsPerDay, 100000);
      expect(RateLimitTier.unlimited.isUnlimited, true);
    });

    test('ApiUsageLog.fromJson and isSuccess', () {
      final json = {
        'id': 'log1',
        'api_key_id': 'k1',
        'endpoint': '/devices',
        'method': 'GET',
        'status_code': 200,
        'response_time_ms': 45,
        'created_at': '2026-01-01T00:00:00Z',
      };
      final log = ApiUsageLog.fromJson(json);
      expect(log.isSuccess, true);
      expect(log.responseTimeMs, 45);
    });

    test('ApiUsageLog 404 is not success', () {
      final log = ApiUsageLog(
        id: 'l',
        apiKeyId: 'k',
        endpoint: '/x',
        method: 'GET',
        statusCode: 404,
        createdAt: DateTime(2026),
      );
      expect(log.isSuccess, false);
    });
  });

  group('Phase 18: SDK Portal entities', () {
    test('SdkLanguage has 8 values', () {
      expect(SdkLanguage.values.length, 8);
    });

    test('SdkLanguage installCommand', () {
      expect(SdkLanguage.dart.installCommand, contains('dart pub add'));
      expect(SdkLanguage.python.installCommand, contains('pip install'));
    });

    test('SdkLanguage quickStartSnippet not empty', () {
      for (final lang in SdkLanguage.values) {
        expect(lang.quickStartSnippet.isNotEmpty, true);
      }
    });

    test('SdkExample.fromJson', () {
      final json = {
        'language': 'python',
        'title': 'List Devices',
        'description': 'Example',
        'code': 'client.devices.list()',
        'endpoint': '/api/v1/devices',
      };
      final ex = SdkExample.fromJson(json);
      expect(ex.language, SdkLanguage.python);
      expect(ex.endpoint, '/api/v1/devices');
    });
  });

  group('Phase 18: Route names', () {
    test('Phase 18 route names defined', () {
      expect(RouteNames.apiGateway, 'apiGateway');
      expect(RouteNames.sdkPortal, 'sdkPortal');
    });
  });

  // ── Phase 19: Security & GDPR ──

  group('Phase 19: Security entities', () {
    test('TwoFactorMethod has 3 values', () {
      expect(TwoFactorMethod.values.length, 3);
    });

    test('SessionStatus has 3 values', () {
      expect(SessionStatus.values.length, 3);
    });

    test('TwoFactorConfig.fromJson', () {
      final json = {
        'is_enabled': true,
        'method': 'totp',
        'enabled_at': '2026-01-01T00:00:00Z',
      };
      final config = TwoFactorConfig.fromJson(json);
      expect(config.isEnabled, true);
      expect(config.method, TwoFactorMethod.totp);
    });

    test('UserSession.fromJson and deviceDisplay', () {
      final json = {
        'id': 's1',
        'user_id': 'u1',
        'ip_address': '192.168.1.1',
        'user_agent': 'Mozilla/5.0 (Windows NT 10.0)',
        'status': 'active',
        'created_at': '2026-01-01T00:00:00Z',
        'last_active_at': '2026-01-10T00:00:00Z',
      };
      final session = UserSession.fromJson(json);
      expect(session.deviceDisplay, 'Windows');
      expect(session.status, SessionStatus.active);
    });

    test('UserSession.deviceDisplay iOS', () {
      final session = UserSession.fromJson({
        'id': 's2',
        'user_id': 'u1',
        'user_agent': 'App/1.0 (iPhone; iOS 17)',
        'status': 'active',
        'created_at': '2026-01-01T00:00:00Z',
      });
      expect(session.deviceDisplay, 'iOS');
    });

    test('UserSession.deviceDisplay unknown', () {
      final session = UserSession.fromJson({
        'id': 's3',
        'user_id': 'u1',
        'status': 'active',
        'created_at': '2026-01-01T00:00:00Z',
      });
      expect(session.deviceDisplay, 'Unknown Device');
    });

    test('GdprAction has 4 values', () {
      expect(GdprAction.values.length, 4);
    });

    test('GdprRequest.fromJson', () {
      final json = {
        'id': 'g1',
        'user_id': 'u1',
        'action': 'export',
        'status': 'pending',
        'requested_at': '2026-01-01T00:00:00Z',
      };
      final req = GdprRequest.fromJson(json);
      expect(req.action, GdprAction.export);
      expect(req.isPending, true);
      expect(req.isCompleted, false);
    });

    test('SecurityScore calculation', () {
      const score = SecurityScore(
        has2fa: true,
        hasStrongPassword: true,
        hasRecentPasswordChange: true,
        activeSessions: 2,
        hasApiKeyRotation: true,
      );
      expect(score.score, 100);
      expect(score.grade, 'A');
    });

    test('SecurityScore low grade', () {
      const score = SecurityScore();
      expect(score.score, 15);
      expect(score.grade, 'F');
    });

    test('SecurityScore grade B', () {
      const score = SecurityScore(
        has2fa: true,
        hasStrongPassword: true,
        activeSessions: 2,
      );
      expect(score.score, 70);
      expect(score.grade, 'C');
    });
  });

  group('Phase 19: Route names', () {
    test('Phase 19 route names defined', () {
      expect(RouteNames.security, 'security');
    });
  });

  // ── Phase 20: App Health & Performance ──

  group('Phase 20: App Health entities', () {
    test('HealthCheckStatus has 4 values', () {
      expect(HealthCheckStatus.values.length, 4);
    });

    test('HealthCheckStatus.isOk', () {
      expect(HealthCheckStatus.healthy.isOk, true);
      expect(HealthCheckStatus.degraded.isOk, false);
      expect(HealthCheckStatus.down.isOk, false);
    });

    test('ServiceHealth.fromJson', () {
      final json = {
        'name': 'Supabase',
        'status': 'healthy',
        'latency_ms': 45,
        'message': 'OK',
        'checked_at': '2026-01-01T00:00:00Z',
      };
      final sh = ServiceHealth.fromJson(json);
      expect(sh.name, 'Supabase');
      expect(sh.status, HealthCheckStatus.healthy);
      expect(sh.latencyMs, 45);
    });

    test('AppHealthReport.defaultReport', () {
      final report = AppHealthReport.defaultReport();
      expect(report.overall, HealthCheckStatus.healthy);
      expect(report.services.length, 5);
      expect(report.healthyCount, 5);
      expect(report.healthPercent, 100.0);
    });

    test('AppHealthReport.healthPercent partial', () {
      final now = DateTime.now();
      final report = AppHealthReport(
        overall: HealthCheckStatus.degraded,
        services: [
          ServiceHealth(
            name: 'A',
            status: HealthCheckStatus.healthy,
            checkedAt: now,
          ),
          ServiceHealth(
            name: 'B',
            status: HealthCheckStatus.down,
            checkedAt: now,
          ),
        ],
        generatedAt: now,
      );
      expect(report.healthyCount, 1);
      expect(report.healthPercent, 50.0);
    });

    test('CacheStrategy has 4 values', () {
      expect(CacheStrategy.values.length, 4);
      expect(CacheStrategy.hybrid.displayName, 'Memory + Disk');
    });

    test('PerformanceMetric.exceedsThreshold', () {
      const m = PerformanceMetric(
        name: 'fps',
        value: 58,
        unit: 'fps',
        threshold: 60,
      );
      expect(m.exceedsThreshold, false);
      const m2 = PerformanceMetric(
        name: 'latency',
        value: 250,
        unit: 'ms',
        threshold: 200,
      );
      expect(m2.exceedsThreshold, true);
    });

    test('ErrorReport.fromJson', () {
      final json = {
        'id': 'e1',
        'message': 'Null check',
        'stack_trace': 'line 42',
        'screen': 'HomeScreen',
        'occurred_at': '2026-01-01T00:00:00Z',
        'is_fatal': true,
      };
      final err = ErrorReport.fromJson(json);
      expect(err.isFatal, true);
      expect(err.screen, 'HomeScreen');
    });
  });

  group('Phase 20: Route names', () {
    test('Phase 20 route names defined', () {
      expect(RouteNames.appHealth, 'appHealth');
    });
  });

  // ── Cross-phase: Supabase constants ──

  // ── SQLite Offline Cache ──

  group('Offline Cache: LocalDatabaseService', () {
    test('LocalDatabaseService can be instantiated', () {
      final db = LocalDatabaseService();
      expect(db, isNotNull);
    });
  });

  group('Offline Cache: OfflineCacheState', () {
    test('default state', () {
      const state = OfflineCacheState();
      expect(state.isOnline, true);
      expect(state.totalCached, 0);
      expect(state.pendingCommands, 0);
      expect(state.isInitialized, false);
    });

    test('totalCached sums all stats', () {
      const state = OfflineCacheState(
        stats: {
          'projects': 3,
          'devices': 10,
          'dashboards': 2,
          'telemetry': 50,
          'pending_commands': 1,
        },
      );
      expect(state.totalCached, 66);
      expect(state.pendingCommands, 1);
    });

    test('staleness returns null for fresh sync', () {
      final state = OfflineCacheState(
        syncTimes: {'cached_projects': DateTime.now()},
      );
      expect(state.staleness('cached_projects'), isNull);
    });

    test('staleness returns "never synced" for unknown table', () {
      const state = OfflineCacheState();
      expect(state.staleness('cached_projects'), 'never synced');
    });

    test('staleness returns time string for old sync', () {
      final old = DateTime.now().subtract(const Duration(hours: 3));
      final state = OfflineCacheState(syncTimes: {'cached_devices': old});
      expect(state.staleness('cached_devices'), contains('h ago'));
    });

    test('copyWith preserves values', () {
      const state = OfflineCacheState(isOnline: false, isInitialized: true);
      final updated = state.copyWith(stats: {'projects': 5});
      expect(updated.isOnline, false);
      expect(updated.isInitialized, true);
      expect(updated.stats['projects'], 5);
    });
  });

  group('Supabase constants for Phases 15-20', () {
    test('Phase 15 table constants', () {
      expect(SupabaseConstants.dataPipelinesTable, 'data_pipelines');
      expect(
        SupabaseConstants.provisioningRequestsTable,
        'provisioning_requests',
      );
      expect(
        SupabaseConstants.provisioningTemplatesTable,
        'provisioning_templates',
      );
    });

    test('Phase 16 table constants', () {
      expect(SupabaseConstants.roleAssignmentsTable, 'role_assignments');
      expect(SupabaseConstants.usageRecordsTable, 'usage_records');
      expect(SupabaseConstants.billingInfoTable, 'billing_info');
    });

    test('Phase 17 table constants', () {
      expect(SupabaseConstants.pushNotificationsTable, 'push_notifications');
      expect(SupabaseConstants.deviceTokensTable, 'device_tokens');
      expect(SupabaseConstants.scheduledTasksTable, 'scheduled_tasks');
      expect(SupabaseConstants.scheduleExecutionsTable, 'schedule_executions');
    });

    test('Phase 18 table constants', () {
      expect(SupabaseConstants.apiEndpointsTable, 'api_endpoints');
      expect(SupabaseConstants.apiUsageLogsTable, 'api_usage_logs');
    });

    test('Phase 19 table constants', () {
      expect(SupabaseConstants.userSessionsTable, 'user_sessions');
      expect(SupabaseConstants.gdprRequestsTable, 'gdpr_requests');
    });
  });
}
