import 'voice_capability.dart';

enum VoiceCommandSource {
  nativeVoice,
  alexa,
  googleHome;

  String get displayName => switch (this) {
    nativeVoice => 'NexIoza Voice',
    alexa => 'Amazon Alexa',
    googleHome => 'Google Home',
  };
}

class VoiceCommandRequest {
  final String deviceId;
  final VoiceCapabilityType capabilityType;
  final String action;
  final dynamic value;
  final String userId;
  final String projectId;
  final VoiceCommandSource source;
  final String? correlationId;

  const VoiceCommandRequest({
    required this.deviceId,
    required this.capabilityType,
    required this.action,
    this.value,
    required this.userId,
    required this.projectId,
    required this.source,
    this.correlationId,
  });

  String get commandType => switch (action) {
    'turnOn' || 'turnOff' => 'set_power',
    'setBrightness' => 'set_brightness',
    'setFanSpeed' => 'set_fan_speed',
    'setColor' => 'set_color',
    'lock' => 'lock',
    'unlock' => 'unlock',
    'openValve' => 'open_valve',
    'closeValve' => 'close_valve',
    'setTemperature' => 'set_temperature',
    'setMode' => 'set_mode',
    _ => action,
  };

  Map<String, dynamic> get commandPayload {
    final payload = <String, dynamic>{'source': source.name};

    switch (action) {
      case 'turnOn':
        payload['is_on'] = true;
      case 'turnOff':
        payload['is_on'] = false;
      case 'setBrightness':
        payload['brightness'] = value;
      case 'setFanSpeed':
        payload['fan_speed'] = value;
      case 'setColor':
        payload['color'] = value;
      case 'lock':
        payload['locked'] = true;
      case 'unlock':
        payload['locked'] = false;
      case 'openValve':
        payload['is_on'] = true;
      case 'closeValve':
        payload['is_on'] = false;
      case 'setTemperature':
        payload['target_temperature'] = value;
      case 'setMode':
        payload['mode'] = value;
      default:
        if (value != null) payload['value'] = value;
    }

    if (correlationId != null) {
      payload['correlation_id'] = correlationId;
    }

    return payload;
  }

  Map<String, dynamic> toJson() => {
    'device_id': deviceId,
    'capability_type': capabilityType.name,
    'action': action,
    if (value != null) 'value': value,
    'user_id': userId,
    'project_id': projectId,
    'source': source.name,
    if (correlationId != null) 'correlation_id': correlationId,
  };
}

class VoiceCommandResult {
  final bool success;
  final String? commandId;
  final String message;
  final dynamic newState;
  final bool isAsync;

  const VoiceCommandResult({
    required this.success,
    this.commandId,
    required this.message,
    this.newState,
    this.isAsync = false,
  });

  factory VoiceCommandResult.ok({
    String? commandId,
    required String message,
    dynamic newState,
    bool isAsync = false,
  }) => VoiceCommandResult(
    success: true,
    commandId: commandId,
    message: message,
    newState: newState,
    isAsync: isAsync,
  );

  factory VoiceCommandResult.error(String message) =>
      VoiceCommandResult(success: false, message: message);

  Map<String, dynamic> toJson() => {
    'success': success,
    if (commandId != null) 'command_id': commandId,
    'message': message,
    if (newState != null) 'new_state': newState,
    'is_async': isAsync,
  };
}

class VoiceStateQuery {
  final String deviceId;
  final VoiceCapabilityType capabilityType;
  final String userId;
  final String projectId;

  const VoiceStateQuery({
    required this.deviceId,
    required this.capabilityType,
    required this.userId,
    required this.projectId,
  });
}

class VoiceStateResult {
  final VoiceCapabilityType capabilityType;
  final dynamic value;
  final String? unit;
  final bool isOnline;
  final DateTime? lastUpdated;

  const VoiceStateResult({
    required this.capabilityType,
    this.value,
    this.unit,
    required this.isOnline,
    this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
    'capability_type': capabilityType.name,
    if (value != null) 'value': value,
    if (unit != null) 'unit': unit,
    'is_online': isOnline,
    if (lastUpdated != null) 'last_updated': lastUpdated!.toIso8601String(),
  };
}
