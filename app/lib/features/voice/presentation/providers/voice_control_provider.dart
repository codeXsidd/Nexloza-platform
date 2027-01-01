import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/voice/speech_service.dart';
import '../../../../core/voice/tts_service.dart';
import '../../../../core/voice/voice_capability.dart';
import '../../../../core/voice/voice_command_adapter.dart';
import '../../../../core/voice/voice_command_service.dart';
import '../../../../core/voice/voice_intent.dart';
import '../../../../shared/models/result.dart';

class VoiceMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  VoiceMessage({required this.text, required this.isUser, DateTime? timestamp})
    : timestamp = timestamp ?? DateTime.now();
}

class VoiceControlState {
  final SpeechStatus speechStatus;
  final String partialTranscript;
  final List<VoiceMessage> messages;
  final bool micPermissionGranted;
  final String? error;
  final bool isProcessing;

  const VoiceControlState({
    this.speechStatus = SpeechStatus.idle,
    this.partialTranscript = '',
    this.messages = const [],
    this.micPermissionGranted = false,
    this.error,
    this.isProcessing = false,
  });

  VoiceControlState copyWith({
    SpeechStatus? speechStatus,
    String? partialTranscript,
    List<VoiceMessage>? messages,
    bool? micPermissionGranted,
    String? error,
    bool? isProcessing,
  }) => VoiceControlState(
    speechStatus: speechStatus ?? this.speechStatus,
    partialTranscript: partialTranscript ?? this.partialTranscript,
    messages: messages ?? this.messages,
    micPermissionGranted: micPermissionGranted ?? this.micPermissionGranted,
    error: error,
    isProcessing: isProcessing ?? this.isProcessing,
  );
}

class VoiceControlNotifier extends StateNotifier<VoiceControlState> {
  final SpeechService _speech;
  final TtsService _tts;
  final VoiceCommandService _commandService;
  final VoiceIntentResolver _intentResolver;

  String? _activeProjectId;
  String? _activeUserId;
  List<VoiceCapability> _capabilities = [];

  StreamSubscription<SpeechResult>? _resultSub;
  StreamSubscription<SpeechStatus>? _statusSub;

  VoiceControlNotifier(this._speech, this._tts, this._commandService)
    : _intentResolver = const VoiceIntentResolver(),
      super(const VoiceControlState());

  Future<void> initialize({
    required String projectId,
    required String userId,
    required List<VoiceCapability> capabilities,
  }) async {
    _activeProjectId = projectId;
    _activeUserId = userId;
    _capabilities = capabilities;

    final micStatus = await Permission.microphone.status;
    state = state.copyWith(micPermissionGranted: micStatus.isGranted);

    if (!micStatus.isGranted) {
      final result = await Permission.microphone.request();
      state = state.copyWith(micPermissionGranted: result.isGranted);
    }

    if (state.micPermissionGranted) {
      await _speech.initialize();
    }

    _statusSub = _speech.statusStream.listen((status) {
      state = state.copyWith(speechStatus: status);
    });

    _resultSub = _speech.resultStream.listen((result) {
      state = state.copyWith(partialTranscript: result.transcript);
      if (result.isFinal) {
        _processFinalTranscript(result.transcript);
      }
    });

    _addBotMessage(
      'Voice control ready. Tap the microphone and speak a command.',
    );
  }

  Future<void> startListening() async {
    if (!state.micPermissionGranted) {
      _addBotMessage('Microphone permission is required for voice control.');
      return;
    }

    state = state.copyWith(partialTranscript: '', error: null);
    await _speech.startListening();
  }

  Future<void> stopListening() async {
    await _speech.stopListening();
  }

  Future<void> cancelListening() async {
    await _speech.cancelListening();
    state = state.copyWith(partialTranscript: '');
  }

  Future<void> _processFinalTranscript(String transcript) async {
    if (transcript.trim().isEmpty) return;

    _addUserMessage(transcript);
    state = state.copyWith(isProcessing: true);

    final intent = _intentResolver.resolve(transcript, _capabilities);

    switch (intent.intentType) {
      case VoiceIntentType.deviceControl:
        await _handleDeviceControl(intent);
      case VoiceIntentType.deviceQuery:
        await _handleDeviceQuery(intent);
      case VoiceIntentType.sensorQuery:
        await _handleSensorQuery(intent);
      case VoiceIntentType.projectQuery:
        await _handleProjectQuery(intent);
      case VoiceIntentType.deviceSelect:
        _addBotMessage('Device selection is not yet supported via voice.');
      case VoiceIntentType.help:
        _showHelp();
      case VoiceIntentType.cancel:
        _addBotMessage('Cancelled.');
      case VoiceIntentType.unsupported:
        _addBotMessage(
          "I didn't understand that command. Say \"help\" to see what I can do.",
        );
    }

    state = state.copyWith(isProcessing: false);
  }

  Future<void> _handleDeviceControl(VoiceIntent intent) async {
    if (intent.deviceName == null) {
      _addBotMessage('Which device would you like to control?');
      return;
    }

    if (_activeProjectId == null || _activeUserId == null) {
      _addBotMessage('No active project selected.');
      return;
    }

    final findResult = await _commandService.findDevicesByName(
      name: intent.deviceName!,
      projectId: _activeProjectId!,
    );

    switch (findResult) {
      case Success(data: final matches):
        if (matches.isEmpty) {
          _addBotMessage('No device found matching "${intent.deviceName}".');
          return;
        }
        if (matches.length > 1) {
          final names = matches.map((m) => m.deviceName).join(', ');
          _addBotMessage(
            'Multiple devices found: $names. Please be more specific.',
          );
          return;
        }

        final device = matches.first;
        if (intent.needsConfirmation) {
          _addBotMessage(
            'Are you sure you want to ${intent.action} ${device.deviceName}? '
            '(Confirmation not yet implemented — executing directly.)',
          );
        }

        final request = VoiceCommandRequest(
          deviceId: device.deviceId,
          capabilityType: intent.capabilityType ?? VoiceCapabilityType.power,
          action: intent.action ?? 'turnOn',
          value: intent.value,
          userId: _activeUserId!,
          projectId: _activeProjectId!,
          source: VoiceCommandSource.nativeVoice,
        );

        final cmdResult = await _commandService.executeCommand(request);
        switch (cmdResult) {
          case Success(data: final result):
            _addBotMessage(result.message);
            _tts.speak(result.message);
          case ResultFailure(failure: final f):
            _addBotMessage('Error: ${f.message}');
        }

      case ResultFailure(failure: final f):
        _addBotMessage('Error finding device: ${f.message}');
    }
  }

  Future<void> _handleDeviceQuery(VoiceIntent intent) async {
    if (intent.deviceName == null) {
      _addBotMessage('Which device do you want to check?');
      return;
    }

    final findResult = await _commandService.findDevicesByName(
      name: intent.deviceName!,
      projectId: _activeProjectId!,
    );

    switch (findResult) {
      case Success(data: final matches):
        if (matches.isEmpty) {
          _addBotMessage('No device found matching "${intent.deviceName}".');
          return;
        }
        final device = matches.first;
        final stateResult = await _commandService.queryDeviceState(
          device.deviceId,
        );
        switch (stateResult) {
          case Success(data: final deviceState):
            final status = deviceState.isOnline ? 'online' : 'offline';
            _addBotMessage('${deviceState.deviceName} is $status.');
            _tts.speak('${deviceState.deviceName} is $status.');
          case ResultFailure(failure: final f):
            _addBotMessage('Error: ${f.message}');
        }

      case ResultFailure(failure: final f):
        _addBotMessage('Error: ${f.message}');
    }
  }

  Future<void> _handleSensorQuery(VoiceIntent intent) async {
    if (intent.deviceName == null) {
      _addBotMessage('Which device sensor do you want to read?');
      return;
    }

    final findResult = await _commandService.findDevicesByName(
      name: intent.deviceName!,
      projectId: _activeProjectId!,
    );

    switch (findResult) {
      case Success(data: final matches):
        if (matches.isEmpty) {
          _addBotMessage('No device found matching "${intent.deviceName}".');
          return;
        }
        final stateResult = await _commandService.queryDeviceState(
          matches.first.deviceId,
        );
        switch (stateResult) {
          case Success(data: final deviceState):
            final sensors = deviceState.state['sensors'];
            if (sensors == null || (sensors as Map).isEmpty) {
              _addBotMessage(
                'No sensor readings available for ${deviceState.deviceName}.',
              );
              return;
            }
            final buffer = StringBuffer('${deviceState.deviceName} sensors:\n');
            for (final entry in sensors.entries) {
              final data = entry.value as Map;
              buffer.writeln('  ${entry.key}: ${data['value']}');
            }
            final msg = buffer.toString().trim();
            _addBotMessage(msg);
            _tts.speak(msg);
          case ResultFailure(failure: final f):
            _addBotMessage('Error: ${f.message}');
        }

      case ResultFailure(failure: final f):
        _addBotMessage('Error: ${f.message}');
    }
  }

  Future<void> _handleProjectQuery(VoiceIntent intent) async {
    if (_activeProjectId == null) {
      _addBotMessage('No active project selected.');
      return;
    }

    switch (intent.action) {
      case 'listOfflineDevices':
        final result = await _commandService.queryProjectDevices(
          projectId: _activeProjectId!,
          offlineOnly: true,
        );
        switch (result) {
          case Success(data: final devices):
            if (devices.isEmpty) {
              _addBotMessage('All devices are online.');
              _tts.speak('All devices are online.');
            } else {
              final names = devices.map((d) => d.deviceName).join(', ');
              _addBotMessage('Offline devices: $names');
              _tts.speak('${devices.length} devices are offline.');
            }
          case ResultFailure(failure: final f):
            _addBotMessage('Error: ${f.message}');
        }

      case 'listOnlineDevices':
        final result = await _commandService.queryProjectDevices(
          projectId: _activeProjectId!,
          onlineOnly: true,
        );
        switch (result) {
          case Success(data: final devices):
            _addBotMessage('${devices.length} online devices.');
            _tts.speak('${devices.length} devices are online.');
          case ResultFailure(failure: final f):
            _addBotMessage('Error: ${f.message}');
        }

      case 'showAlarms':
        _addBotMessage('Alarm voice queries coming in a future update.');

      default:
        _addBotMessage("I couldn't process that query.");
    }
  }

  void _showHelp() {
    const help = '''Available voice commands:
• "Turn on/off [device name]"
• "Set brightness of [device] to [value]%"
• "Set fan speed of [device] to [value]%"
• "Set [device] to [color]"
• "Set temperature to [value] degrees"
• "Lock/Unlock [device]"
• "Open/Close [device]"
• "What's the temperature?"
• "What's the humidity?"
• "Which devices are offline?"
• "Status of [device]"
• "Cancel" to stop
• "Help" to see this list''';
    _addBotMessage(help);
  }

  void _addUserMessage(String text) {
    state = state.copyWith(
      messages: [
        ...state.messages,
        VoiceMessage(text: text, isUser: true),
      ],
    );
  }

  void _addBotMessage(String text) {
    state = state.copyWith(
      messages: [
        ...state.messages,
        VoiceMessage(text: text, isUser: false),
      ],
    );
  }

  @override
  void dispose() {
    _resultSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}

final voiceControlProvider =
    StateNotifierProvider.autoDispose<VoiceControlNotifier, VoiceControlState>((
      ref,
    ) {
      return VoiceControlNotifier(
        ref.watch(speechServiceProvider),
        ref.watch(ttsServiceProvider),
        ref.watch(voiceCommandServiceProvider),
      );
    });
