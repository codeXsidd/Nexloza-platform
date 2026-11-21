import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum SpeechStatus { idle, listening, processing, error, unavailable }

class SpeechResult {
  final String transcript;
  final bool isFinal;
  final double confidence;

  const SpeechResult({
    required this.transcript,
    required this.isFinal,
    this.confidence = 0.0,
  });
}

class SpeechConfig {
  final String language;
  final int listenTimeoutSeconds;
  final int pauseForSeconds;

  const SpeechConfig({
    this.language = 'en-US',
    this.listenTimeoutSeconds = 30,
    this.pauseForSeconds = 3,
  });
}

class SpeechService {
  final SpeechToText _speech = SpeechToText();
  final _resultController = StreamController<SpeechResult>.broadcast();
  final _statusController = StreamController<SpeechStatus>.broadcast();

  bool _initialized = false;
  bool _available = false;
  SpeechStatus _status = SpeechStatus.idle;

  bool get isAvailable => _available;
  SpeechStatus get status => _status;
  Stream<SpeechResult> get resultStream => _resultController.stream;
  Stream<SpeechStatus> get statusStream => _statusController.stream;

  Future<bool> initialize() async {
    if (_initialized) return _available;

    try {
      _available = await _speech.initialize(
        onStatus: _onStatus,
        onError: _onError,
      );
      _initialized = true;

      if (!_available) {
        _updateStatus(SpeechStatus.unavailable);
      }

      return _available;
    } catch (e) {
      _available = false;
      _initialized = true;
      _updateStatus(SpeechStatus.unavailable);
      return false;
    }
  }

  Future<void> startListening({SpeechConfig? config}) async {
    if (!_initialized) {
      await initialize();
    }

    if (!_available) {
      _updateStatus(SpeechStatus.unavailable);
      return;
    }

    final cfg = config ?? const SpeechConfig();

    _updateStatus(SpeechStatus.listening);

    await _speech.listen(
      onResult: (result) {
        _resultController.add(
          SpeechResult(
            transcript: result.recognizedWords,
            isFinal: result.finalResult,
            confidence: result.hasConfidenceRating ? result.confidence : 0.0,
          ),
        );

        if (result.finalResult) {
          _updateStatus(SpeechStatus.processing);
        }
      },
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.confirmation,
        cancelOnError: true,
        listenFor: Duration(seconds: cfg.listenTimeoutSeconds),
        pauseFor: Duration(seconds: cfg.pauseForSeconds),
        localeId: cfg.language,
      ),
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _updateStatus(SpeechStatus.idle);
  }

  Future<void> cancelListening() async {
    await _speech.cancel();
    _updateStatus(SpeechStatus.idle);
  }

  void _onStatus(String status) {
    if (status == 'listening') {
      _updateStatus(SpeechStatus.listening);
    } else if (status == 'notListening' || status == 'done') {
      if (_status == SpeechStatus.listening) {
        _updateStatus(SpeechStatus.processing);
      }
    }
  }

  void _onError(dynamic error) {
    _updateStatus(SpeechStatus.error);
    _resultController.addError(error.toString());
  }

  void _updateStatus(SpeechStatus newStatus) {
    _status = newStatus;
    _statusController.add(newStatus);
  }

  void dispose() {
    _speech.cancel();
    _resultController.close();
    _statusController.close();
  }
}

final speechServiceProvider = Provider<SpeechService>((ref) {
  final service = SpeechService();
  ref.onDispose(service.dispose);
  return service;
});
