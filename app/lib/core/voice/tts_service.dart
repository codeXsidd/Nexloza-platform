import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsStatus { idle, speaking }

class TtsService {
  final FlutterTts _tts = FlutterTts();
  final _statusController = StreamController<TtsStatus>.broadcast();
  TtsStatus _status = TtsStatus.idle;

  TtsStatus get status => _status;
  Stream<TtsStatus> get statusStream => _statusController.stream;

  Future<void> initialize() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() => _setStatus(TtsStatus.speaking));
    _tts.setCompletionHandler(() => _setStatus(TtsStatus.idle));
    _tts.setCancelHandler(() => _setStatus(TtsStatus.idle));
    _tts.setErrorHandler((_) => _setStatus(TtsStatus.idle));
  }

  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    await _tts.stop();
    _setStatus(TtsStatus.speaking);
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    _setStatus(TtsStatus.idle);
  }

  void _setStatus(TtsStatus s) {
    _status = s;
    _statusController.add(s);
  }

  void dispose() {
    _tts.stop();
    _statusController.close();
  }
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  service.initialize();
  ref.onDispose(service.dispose);
  return service;
});
