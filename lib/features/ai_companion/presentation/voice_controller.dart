import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'widgets/krishi_robot_avatar.dart';

/// Supported regional voice locale tags for India.
abstract final class VoiceLocales {
  static String forLanguageCode(String code) {
    switch (code) {
      case 'hi':
        return 'hi-IN';
      case 'mr':
        return 'mr-IN';
      case 'en':
      default:
        return 'en-IN';
    }
  }
}

/// Abstracted speech input adapter enabling hardware-free unit testing.
abstract interface class SpeechInputAdapter {
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String errorMsg) onError,
  });
  Future<void> listen({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(double level)? onSoundLevel,
  });
  Future<void> stop();
  Future<void> cancel();
  Future<List<String>> availableLocales();
}

/// Abstracted TTS adapter enabling hardware-free unit testing.
abstract interface class TtsOutputAdapter {
  Future<void> setLanguage(String localeId);
  Future<void> setSpeechRate(double rate);
  Future<void> speak(String text);
  Future<void> stop();
  Future<bool> isLanguageAvailable(String localeId);
  void setHandlers({
    required VoidCallback onStart,
    required VoidCallback onComplete,
    required VoidCallback onCancel,
    required void Function(String msg) onError,
    void Function(String word, int start, int end)? onProgress,
    VoidCallback? onPause,
    VoidCallback? onContinue,
  });
}

class DeviceSpeechInputAdapter implements SpeechInputAdapter {
  DeviceSpeechInputAdapter() : _stt = SpeechToText();
  final SpeechToText _stt;

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String errorMsg) onError,
  }) {
    return _stt.initialize(
      onStatus: onStatus,
      onError: (SpeechRecognitionError e) => onError(e.errorMsg),
    );
  }

  @override
  Future<void> listen({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(double level)? onSoundLevel,
  }) async {
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        localeId: localeId,
      ),
      onSoundLevelChange: onSoundLevel,
      onResult: (SpeechRecognitionResult res) =>
          onResult(res.recognizedWords, res.finalResult),
    );
  }

  @override
  Future<void> stop() => _stt.stop();

  @override
  Future<void> cancel() => _stt.cancel();

  @override
  Future<List<String>> availableLocales() async {
    final List<LocaleName> locales = await _stt.locales();
    return locales.map((LocaleName l) => l.localeId).toList();
  }
}

class DeviceTtsOutputAdapter implements TtsOutputAdapter {
  DeviceTtsOutputAdapter() : _tts = FlutterTts();
  final FlutterTts _tts;

  @override
  Future<void> setLanguage(String localeId) async {
    await _tts.setLanguage(localeId);
  }

  @override
  Future<void> setSpeechRate(double rate) async {
    await _tts.setSpeechRate(rate);
  }

  @override
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }

  @override
  Future<bool> isLanguageAvailable(String localeId) async {
    final dynamic res = await _tts.isLanguageAvailable(localeId);
    return res == true || res == 1;
  }

  @override
  void setHandlers({
    required VoidCallback onStart,
    required VoidCallback onComplete,
    required VoidCallback onCancel,
    required void Function(String msg) onError,
    void Function(String word, int start, int end)? onProgress,
    VoidCallback? onPause,
    VoidCallback? onContinue,
  }) {
    _tts.setStartHandler(onStart);
    _tts.setCompletionHandler(onComplete);
    _tts.setCancelHandler(onCancel);
    _tts.setErrorHandler((dynamic msg) => onError(msg.toString()));
    if (onProgress != null) {
      _tts.setProgressHandler((String text, int start, int end, String word) {
        onProgress(word, start, end);
      });
    }
    if (onPause != null) {
      _tts.setPauseHandler(onPause);
    }
    if (onContinue != null) {
      _tts.setContinueHandler(onContinue);
    }
  }
}

/// Coordinates STT voice input, Android TTS voice responses, speech-driven
/// mouth shape synchronization, and live [KrishiRobotState] transitions.
class KrishiVoiceController extends ChangeNotifier {
  KrishiVoiceController({
    SpeechInputAdapter? speechAdapter,
    TtsOutputAdapter? ttsAdapter,
  })  : _speech = speechAdapter ?? DeviceSpeechInputAdapter(),
        _tts = ttsAdapter ?? DeviceTtsOutputAdapter() {
    _tts.setHandlers(
      onStart: () {
        _isSpeaking = true;
        _isSpeechPaused = false;
        _mouthShape = KrishiMouthShape.slightlyOpen;
        _robotState = KrishiRobotState.speaking;
        notifyListeners();
      },
      onComplete: _handleSpeechFinished,
      onCancel: _handleSpeechFinished,
      onError: (String msg) {
        _isSpeaking = false;
        _isSpeechPaused = false;
        _mouthShape = KrishiMouthShape.closed;
        _statusMessage = 'Voice output error: $msg';
        _robotState = KrishiRobotState.error;
        notifyListeners();
      },
      onProgress: (String word, int start, int end) {
        if (!_isSpeaking || _isSpeechPaused) return;
        _mouthShape = mouthShapeForWord(word);
        notifyListeners();
      },
      onPause: () {
        if (!_isSpeaking) return;
        _isSpeechPaused = true;
        _mouthShape = KrishiMouthShape.closed;
        notifyListeners();
      },
      onContinue: () {
        if (!_isSpeaking) return;
        _isSpeechPaused = false;
        _mouthShape = KrishiMouthShape.slightlyOpen;
        notifyListeners();
      },
    );
  }

  final SpeechInputAdapter _speech;
  final TtsOutputAdapter _tts;

  bool _disposed = false;
  bool _speechAvailable = false;
  bool _speechInitialized = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isSpeechPaused = false;
  bool _autoSpeak = true;
  bool _isOffline = false;
  double _speechRate = 0.5;
  double _soundLevel = 0.0;
  String _languageCode = 'en';
  String _partialTranscript = '';
  String _lastSpokenText = '';
  String? _statusMessage;
  KrishiRobotState _robotState = KrishiRobotState.idle;
  KrishiMouthShape _mouthShape = KrishiMouthShape.closed;

  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  bool get isSpeechPaused => _isSpeechPaused;
  bool get autoSpeak => _autoSpeak;
  double get speechRate => _speechRate;
  double get soundLevel => _soundLevel;
  String get languageCode => _languageCode;
  String get partialTranscript => _partialTranscript;
  String get lastSpokenText => _lastSpokenText;
  String? get statusMessage => _statusMessage;
  KrishiRobotState get robotState => _robotState;
  KrishiMouthShape get mouthShape => _mouthShape;

  /// Approximate speech-driven mouth shape mapping derived from TTS word
  /// progress callbacks (not exact phoneme-level viseme timing).
  static KrishiMouthShape mouthShapeForWord(String word) {
    final String w = word.trim().toLowerCase();
    if (w.isEmpty) return KrishiMouthShape.closed;
    if (w.contains('o') || w.contains('u') || w.contains('ओ') || w.contains('उ')) {
      return KrishiMouthShape.roundedO;
    }
    if (w.contains('a') || w.contains('आ')) {
      return KrishiMouthShape.fullyOpen;
    }
    if (w.contains('e') || w.contains('i') || w.contains('इ') || w.contains('ए')) {
      return KrishiMouthShape.wide;
    }
    if (w.startsWith('m') || w.startsWith('b') || w.startsWith('p')) {
      return KrishiMouthShape.closed;
    }
    return KrishiMouthShape.slightlyOpen;
  }

  void _handleSpeechFinished() {
    _isSpeaking = false;
    _isSpeechPaused = false;
    _mouthShape = KrishiMouthShape.smile;
    _robotState = _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  void setOfflineMode(bool offline) {
    _isOffline = offline;
    if (!_isListening && !_isSpeaking) {
      _robotState = offline ? KrishiRobotState.offline : KrishiRobotState.idle;
      notifyListeners();
    }
  }

  void setRobotState(KrishiRobotState state) {
    _robotState = state;
    if (state != KrishiRobotState.speaking) {
      _mouthShape = KrishiMouthShape.closed;
    }
    notifyListeners();
  }

  void setLanguageCode(String code) {
    _languageCode = code;
    notifyListeners();
  }

  void setAutoSpeak(bool enabled) {
    _autoSpeak = enabled;
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.25, 0.9);
    await _tts.setSpeechRate(_speechRate);
    notifyListeners();
  }

  Future<void> startListening({
    required void Function(String text, bool isFinal) onTranscript,
  }) async {
    await stopSpeaking();
    _statusMessage = null;

    if (!_speechInitialized) {
      _speechAvailable = await _speech.initialize(
        onStatus: (String s) {
          if (s == 'notListening' || s == 'done') {
            _isListening = false;
            _soundLevel = 0.0;
            if (!_isSpeaking) {
              _robotState =
                  _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
            }
            notifyListeners();
          }
        },
        onError: (String err) {
          _isListening = false;
          _soundLevel = 0.0;
          _statusMessage = 'Speech recognition error: $err';
          _robotState = KrishiRobotState.error;
          notifyListeners();
        },
      );
      _speechInitialized = true;
    }

    if (!_speechAvailable) {
      _statusMessage =
          'Speech recognition is unavailable on this device. Please use text input.';
      _robotState = KrishiRobotState.warning;
      notifyListeners();
      return;
    }

    final String targetLocale = VoiceLocales.forLanguageCode(_languageCode);
    _isListening = true;
    _soundLevel = 0.2;
    _partialTranscript = '';
    _mouthShape = KrishiMouthShape.closed;
    _robotState = KrishiRobotState.listening;
    notifyListeners();

    await _speech.listen(
      localeId: targetLocale,
      onSoundLevel: (double level) {
        _soundLevel = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
        notifyListeners();
      },
      onResult: (String text, bool isFinal) {
        _partialTranscript = text;
        if (isFinal) {
          _isListening = false;
          _soundLevel = 0.0;
          _robotState =
              _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
        }
        onTranscript(text, isFinal);
        notifyListeners();
      },
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
    _soundLevel = 0.0;
    if (!_isSpeaking) {
      _robotState = _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
    }
    notifyListeners();
  }

  Future<void> cancelListening() async {
    await _speech.cancel();
    _isListening = false;
    _soundLevel = 0.0;
    _partialTranscript = '';
    if (!_isSpeaking) {
      _robotState = _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
    }
    notifyListeners();
  }

  Future<void> speak(String text) async {
    final String clean = text.trim();
    if (clean.isEmpty) return;

    // Never listen to own TTS playback.
    if (_isListening) {
      await stopListening();
    }

    String effectiveLocale = VoiceLocales.forLanguageCode(_languageCode);
    try {
      bool langAvailable = await _tts.isLanguageAvailable(effectiveLocale);
      if (!langAvailable && _languageCode == 'mr') {
        if (await _tts.isLanguageAvailable('hi-IN')) {
          effectiveLocale = 'hi-IN';
          langAvailable = true;
        }
      }
      if (!langAvailable && await _tts.isLanguageAvailable('en-IN')) {
        effectiveLocale = 'en-IN';
        langAvailable = true;
      }
      if (!langAvailable && await _tts.isLanguageAvailable('en-US')) {
        effectiveLocale = 'en-US';
        langAvailable = true;
      }

      _lastSpokenText = clean;
      _statusMessage = null;
      if (langAvailable) {
        await _tts.setLanguage(effectiveLocale);
      }
      await _tts.setSpeechRate(_speechRate);
      _isSpeaking = true;
      _isSpeechPaused = false;
      _mouthShape = KrishiMouthShape.slightlyOpen;
      _robotState = KrishiRobotState.speaking;
      notifyListeners();
      await _tts.speak(clean);
    } catch (error) {
      _isSpeaking = false;
      _isSpeechPaused = false;
      _mouthShape = KrishiMouthShape.closed;
      _statusMessage = 'TTS unavailable ($error). Text response is ready.';
      _robotState = _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
      notifyListeners();
    }
  }

  Future<void> replayLast() async {
    if (_lastSpokenText.isNotEmpty) {
      await speak(_lastSpokenText);
    }
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
    _isSpeaking = false;
    _isSpeechPaused = false;
    _mouthShape = KrishiMouthShape.closed;
    _robotState = _isOffline ? KrishiRobotState.offline : KrishiRobotState.idle;
    notifyListeners();
  }
}
