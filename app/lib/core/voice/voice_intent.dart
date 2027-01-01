import 'voice_capability.dart';

enum VoiceIntentType {
  deviceControl,
  deviceQuery,
  sensorQuery,
  projectQuery,
  deviceSelect,
  help,
  cancel,
  unsupported;

  String get displayName => switch (this) {
    deviceControl => 'Device Control',
    deviceQuery => 'Device Query',
    sensorQuery => 'Sensor Query',
    projectQuery => 'Project Query',
    deviceSelect => 'Device Select',
    help => 'Help',
    cancel => 'Cancel',
    unsupported => 'Unsupported',
  };
}

class VoiceIntent {
  final VoiceIntentType intentType;
  final String? deviceName;
  final VoiceCapabilityType? capabilityType;
  final String? action;
  final dynamic value;
  final String rawTranscript;
  final double confidence;

  const VoiceIntent({
    required this.intentType,
    this.deviceName,
    this.capabilityType,
    this.action,
    this.value,
    required this.rawTranscript,
    this.confidence = 1.0,
  });

  bool get needsDeviceDisambiguation =>
      intentType == VoiceIntentType.deviceControl && deviceName == null;

  bool get needsConfirmation =>
      action == 'lock' ||
      action == 'unlock' ||
      (action == 'turnOff' && deviceName?.toLowerCase() == 'all');

  Map<String, dynamic> toJson() => {
    'intent_type': intentType.name,
    if (deviceName != null) 'device_name': deviceName,
    if (capabilityType != null) 'capability_type': capabilityType!.name,
    if (action != null) 'action': action,
    if (value != null) 'value': value,
    'raw_transcript': rawTranscript,
    'confidence': confidence,
  };
}

class VoiceIntentResolver {
  const VoiceIntentResolver();

  static final _turnOn = RegExp(
    r'turn\s+on\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );
  static final _turnOff = RegExp(
    r'turn\s+off\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );
  static final _switchOn = RegExp(
    r'switch\s+on\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );
  static final _switchOff = RegExp(
    r'switch\s+off\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );

  static final _setBrightness = RegExp(
    r'set\s+(?:the\s+)?(?:brightness|light)\s+(?:of\s+(?:the\s+)?(.+?)\s+)?to\s+(\d+)\s*(?:%|percent)?',
    caseSensitive: false,
  );
  static final _setBrightnessAlt = RegExp(
    r'set\s+(?:the\s+)?(.+?)\s+brightness\s+to\s+(\d+)\s*(?:%|percent)?',
    caseSensitive: false,
  );

  static final _setFanSpeed = RegExp(
    r'set\s+(?:the\s+)?(?:fan\s*speed|fan)\s+(?:of\s+(?:the\s+)?(.+?)\s+)?to\s+(\d+)\s*(?:%|percent)?',
    caseSensitive: false,
  );
  static final _setFanSpeedAlt = RegExp(
    r'set\s+(?:the\s+)?(.+?)\s+(?:fan\s*speed|speed)\s+to\s+(\d+)\s*(?:%|percent)?',
    caseSensitive: false,
  );

  static final _setColor = RegExp(
    r'set\s+(?:the\s+)?(.+?)\s+(?:to|color\s+to)\s+(red|green|blue|white|yellow|purple|orange|pink|cyan)',
    caseSensitive: false,
  );
  static final _setColorAlt = RegExp(
    r'(?:change|make)\s+(?:the\s+)?(.+?)\s+(red|green|blue|white|yellow|purple|orange|pink|cyan)',
    caseSensitive: false,
  );

  static final _setTemperature = RegExp(
    r'set\s+(?:the\s+)?(?:temperature|thermostat)\s+(?:of\s+(?:the\s+)?(.+?)\s+)?to\s+(\d+(?:\.\d+)?)\s*(?:°|degrees?|[cCfF])?',
    caseSensitive: false,
  );

  static final _lockDevice = RegExp(
    r'lock\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );
  static final _unlockDevice = RegExp(
    r'unlock\s+(?:the\s+)?(.+)',
    caseSensitive: false,
  );

  static final _openValve = RegExp(
    r'open\s+(?:the\s+)?(.+?)(?:\s+valve)?$',
    caseSensitive: false,
  );
  static final _closeValve = RegExp(
    r'close\s+(?:the\s+)?(.+?)(?:\s+valve)?$',
    caseSensitive: false,
  );

  static final _whatIsTemp = RegExp(
    r"what(?:\s+is|\s*'s)\s+(?:the\s+)?(?:temperature|temp)(?:\s+(?:of|in|at)\s+(?:the\s+)?(.+))?",
    caseSensitive: false,
  );
  static final _whatIsHumidity = RegExp(
    r"what(?:\s+is|\s*'s)\s+(?:the\s+)?humidity(?:\s+(?:of|in|at)\s+(?:the\s+)?(.+))?",
    caseSensitive: false,
  );
  static final _readSensor = RegExp(
    r'(?:read|get|check)\s+(?:the\s+)?(.+?)(?:\s+sensor)?(?:\s+(?:on|of|from)\s+(?:the\s+)?(.+))?$',
    caseSensitive: false,
  );

  static final _devicesOffline = RegExp(
    r'(?:which|what|show|list)\s+(?:devices?\s+(?:(?:are|is)\s+)?)?offline',
    caseSensitive: false,
  );
  static final _devicesOnline = RegExp(
    r'(?:which|what|show|list)\s+(?:devices?\s+(?:(?:are|is)\s+)?)?online',
    caseSensitive: false,
  );
  static final _showAlarms = RegExp(
    r'(?:show|list|what\s+are)\s+(?:the\s+)?(?:active\s+)?alarms?',
    caseSensitive: false,
  );
  static final _deviceStatus = RegExp(
    r"(?:what(?:\s+is|\s*'s)\s+(?:the\s+)?)?status\s+(?:of\s+(?:the\s+)?)?(.+)",
    caseSensitive: false,
  );

  static final _helpCmd = RegExp(
    r'^(?:help|what\s+can\s+(?:you|i)\s+(?:do|say)|commands?)$',
    caseSensitive: false,
  );
  static final _cancelCmd = RegExp(
    r'^(?:cancel|stop|never\s*mind|abort|quit)$',
    caseSensitive: false,
  );

  VoiceIntent resolve(
    String transcript,
    List<VoiceCapability> availableCapabilities,
  ) {
    final text = transcript.trim();
    if (text.isEmpty) {
      return VoiceIntent(
        intentType: VoiceIntentType.unsupported,
        rawTranscript: text,
        confidence: 0,
      );
    }

    // Cancel
    if (_cancelCmd.hasMatch(text)) {
      return VoiceIntent(
        intentType: VoiceIntentType.cancel,
        rawTranscript: text,
      );
    }

    // Help
    if (_helpCmd.hasMatch(text)) {
      return VoiceIntent(intentType: VoiceIntentType.help, rawTranscript: text);
    }

    // Turn on/off
    var match = _turnOn.firstMatch(text) ?? _switchOn.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.power,
        'turnOn',
        true,
        availableCapabilities,
      );
    }
    match = _turnOff.firstMatch(text) ?? _switchOff.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.power,
        'turnOff',
        false,
        availableCapabilities,
      );
    }

    // Brightness
    match = _setBrightness.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.brightness,
        'setBrightness',
        int.tryParse(match.group(2) ?? ''),
        availableCapabilities,
      );
    }
    match = _setBrightnessAlt.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.brightness,
        'setBrightness',
        int.tryParse(match.group(2) ?? ''),
        availableCapabilities,
      );
    }

    // Fan speed
    match = _setFanSpeed.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.fanSpeed,
        'setFanSpeed',
        int.tryParse(match.group(2) ?? ''),
        availableCapabilities,
      );
    }
    match = _setFanSpeedAlt.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.fanSpeed,
        'setFanSpeed',
        int.tryParse(match.group(2) ?? ''),
        availableCapabilities,
      );
    }

    // Color
    match = _setColor.firstMatch(text) ?? _setColorAlt.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.color,
        'setColor',
        match.group(2)?.toLowerCase(),
        availableCapabilities,
      );
    }

    // Temperature setpoint
    match = _setTemperature.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.thermostatMode,
        'setTemperature',
        double.tryParse(match.group(2) ?? ''),
        availableCapabilities,
      );
    }

    // Unlock must be checked before lock (lock regex matches inside "unlock")
    match = _unlockDevice.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.lock,
        'unlock',
        false,
        availableCapabilities,
      );
    }
    match = _lockDevice.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.lock,
        'lock',
        true,
        availableCapabilities,
      );
    }

    // Open / close valve
    match = _openValve.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.valve,
        'openValve',
        true,
        availableCapabilities,
      );
    }
    match = _closeValve.firstMatch(text);
    if (match != null) {
      return _controlIntent(
        text,
        _cleanDeviceName(match.group(1)),
        VoiceCapabilityType.valve,
        'closeValve',
        false,
        availableCapabilities,
      );
    }

    // Sensor queries — temperature
    match = _whatIsTemp.firstMatch(text);
    if (match != null) {
      return VoiceIntent(
        intentType: VoiceIntentType.sensorQuery,
        deviceName: _cleanDeviceName(match.group(1)),
        capabilityType: VoiceCapabilityType.temperatureReading,
        rawTranscript: text,
      );
    }

    // Sensor queries — humidity
    match = _whatIsHumidity.firstMatch(text);
    if (match != null) {
      return VoiceIntent(
        intentType: VoiceIntentType.sensorQuery,
        deviceName: _cleanDeviceName(match.group(1)),
        capabilityType: VoiceCapabilityType.humidityReading,
        rawTranscript: text,
      );
    }

    // Generic sensor read
    match = _readSensor.firstMatch(text);
    if (match != null) {
      return VoiceIntent(
        intentType: VoiceIntentType.sensorQuery,
        deviceName: _cleanDeviceName(match.group(2) ?? match.group(1)),
        capabilityType: VoiceCapabilityType.sensorQuery,
        rawTranscript: text,
        confidence: 0.7,
      );
    }

    // Project queries
    if (_devicesOffline.hasMatch(text) || _devicesOnline.hasMatch(text)) {
      return VoiceIntent(
        intentType: VoiceIntentType.projectQuery,
        action: _devicesOffline.hasMatch(text)
            ? 'listOfflineDevices'
            : 'listOnlineDevices',
        rawTranscript: text,
      );
    }
    if (_showAlarms.hasMatch(text)) {
      return VoiceIntent(
        intentType: VoiceIntentType.projectQuery,
        action: 'showAlarms',
        rawTranscript: text,
      );
    }

    // Device status query
    match = _deviceStatus.firstMatch(text);
    if (match != null) {
      return VoiceIntent(
        intentType: VoiceIntentType.deviceQuery,
        deviceName: _cleanDeviceName(match.group(1)),
        rawTranscript: text,
      );
    }

    // Unsupported
    return VoiceIntent(
      intentType: VoiceIntentType.unsupported,
      rawTranscript: text,
      confidence: 0,
    );
  }

  VoiceIntent _controlIntent(
    String text,
    String? deviceName,
    VoiceCapabilityType capabilityType,
    String action,
    dynamic value,
    List<VoiceCapability> availableCapabilities,
  ) {
    String? resolvedDevice = deviceName;
    double confidence = 1.0;

    if (resolvedDevice != null && availableCapabilities.isNotEmpty) {
      final exactMatch = availableCapabilities.where(
        (c) => c.deviceName.toLowerCase() == resolvedDevice!.toLowerCase(),
      );
      if (exactMatch.isNotEmpty) {
        resolvedDevice = exactMatch.first.deviceName;
      } else {
        final partialMatch = availableCapabilities.where(
          (c) => c.deviceName.toLowerCase().contains(
            resolvedDevice!.toLowerCase(),
          ),
        );
        if (partialMatch.length == 1) {
          resolvedDevice = partialMatch.first.deviceName;
          confidence = 0.8;
        } else if (partialMatch.length > 1) {
          confidence = 0.5;
        }
      }
    }

    return VoiceIntent(
      intentType: VoiceIntentType.deviceControl,
      deviceName: resolvedDevice,
      capabilityType: capabilityType,
      action: action,
      value: value,
      rawTranscript: text,
      confidence: confidence,
    );
  }

  String? _cleanDeviceName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return raw
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.!?,;]+$'), '');
  }
}

const voiceIntentResolver = VoiceIntentResolver();
