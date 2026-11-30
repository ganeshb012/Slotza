import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'i18n.dart';

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechReady = false;

  Future<bool> initSpeech() async {
    if (_speechReady) return true;
    _speechReady = await _speech.initialize();
    return _speechReady;
  }

  Future<void> startListening({
    required String language,
    void Function(String partial)? onPartialResult,
    required void Function(String transcript) onResult,
    required void Function(String error) onError,
    required void Function() onDone,
  }) async {
    final ok = await initSpeech();
    if (!ok) {
      onError('Microphone permission or speech service unavailable on this device.');
      onDone();
      return;
    }

    await _speech.listen(
      localeId: SlotzaI18n.speechLocale(language),
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      listenOptions: stt.SpeechListenOptions(partialResults: true),
      onResult: (result) {
        final words = result.recognizedWords.trim();
        if (words.isNotEmpty) {
          onPartialResult?.call(words);
        }
        if (result.finalResult) {
          if (words.isNotEmpty) {
            onResult(words);
          } else {
            onError('Could not catch that clearly. Please retry or type.');
          }
          onDone();
        }
      },
    );
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<String?> speak(String text, String language) async {
    if (text.trim().isEmpty) return null;
    try {
      await _tts.stop();
      final locale = SlotzaI18n.speechLocale(language);
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
      return null;
    } catch (e) {
      return 'TTS unavailable for $language: $e';
    }
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }
}
