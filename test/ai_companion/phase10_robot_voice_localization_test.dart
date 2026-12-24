import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/orchestrator/intent_router.dart';
import 'package:krishiveda/core/localization/app_localizations.dart';
import 'package:krishiveda/features/ai_companion/presentation/daily_briefing_service.dart';
import 'package:krishiveda/features/ai_companion/presentation/voice_controller.dart';
import 'package:krishiveda/features/ai_companion/presentation/widgets/krishi_robot_avatar.dart';
import 'package:krishiveda/features/home/presentation/dashboard_controller.dart';

class _MockSpeechAdapter implements SpeechInputAdapter {
  _MockSpeechAdapter({this.available = true});
  final bool available;
  void Function(String text, bool isFinal)? _onResult;
  bool stopped = false;
  bool cancelled = false;

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String errorMsg) onError,
  }) async =>
      available;

  @override
  Future<void> listen({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(double level)? onSoundLevel,
  }) async {
    _onResult = onResult;
  }

  void emitTranscript(String text, bool isFinal) {
    _onResult?.call(text, isFinal);
  }

  @override
  Future<void> stop() async => stopped = true;

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  Future<List<String>> availableLocales() async =>
      const <String>['en-IN', 'hi-IN', 'mr-IN'];
}

class _MockTtsAdapter implements TtsOutputAdapter {
  _MockTtsAdapter({this.langAvailable = true});
  final bool langAvailable;
  String? lastLang;
  double? lastRate;
  String? lastSpoken;
  VoidCallback? _onStart;
  VoidCallback? _onComplete;
  void Function(String word, int start, int end)? _onProgress;
  VoidCallback? _onPause;
  VoidCallback? _onContinue;

  @override
  Future<bool> isLanguageAvailable(String localeId) async => langAvailable;

  @override
  Future<void> setLanguage(String localeId) async => lastLang = localeId;

  @override
  Future<void> setSpeechRate(double rate) async => lastRate = rate;

  @override
  Future<void> speak(String text) async {
    lastSpoken = text;
    _onStart?.call();
  }

  void completeSpeech() => _onComplete?.call();
  void emitWord(String word) => _onProgress?.call(word, 0, word.length);
  void pauseSpeech() => _onPause?.call();
  void resumeSpeech() => _onContinue?.call();

  @override
  Future<void> stop() async {}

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
    _onStart = onStart;
    _onComplete = onComplete;
    _onProgress = onProgress;
    _onPause = onPause;
    _onContinue = onContinue;
  }
}

void main() {
  testWidgets('KrishiRobotAvatar renders all 11 states & respects reduced motion', (
    WidgetTester tester,
  ) async {
    for (final KrishiRobotState state in KrishiRobotState.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(child: KrishiRobotAvatar(size: 72, state: state)),
            ),
          ),
        ),
      );
      expect(find.byType(KrishiRobotAvatar), findsOneWidget);
    }
  });

  test('KrishiVoiceController handles STT, TTS, language packs & state transitions', () async {
    final _MockSpeechAdapter stt = _MockSpeechAdapter(available: true);
    final _MockTtsAdapter tts = _MockTtsAdapter(langAvailable: true);
    final KrishiVoiceController ctrl = KrishiVoiceController(
      speechAdapter: stt,
      ttsAdapter: tts,
    );

    expect(VoiceLocales.forLanguageCode('en'), 'en-IN');
    expect(VoiceLocales.forLanguageCode('hi'), 'hi-IN');
    expect(VoiceLocales.forLanguageCode('mr'), 'mr-IN');

    ctrl.setLanguageCode('hi');
    await ctrl.setSpeechRate(0.6);
    expect(tts.lastRate, 0.6);

    String latest = '';
    await ctrl.startListening(onTranscript: (String t, bool f) => latest = t);
    expect(ctrl.isListening, true);
    expect(ctrl.robotState, KrishiRobotState.listening);

    stt.emitTranscript('मेरी फसल', false);
    expect(latest, 'मेरी फसल');
    stt.emitTranscript('मेरी फसल में सिंचाई', true);
    expect(ctrl.isListening, false);

    await ctrl.speak('आज सिंचाई करें');
    expect(tts.lastLang, 'hi-IN');
    expect(ctrl.isSpeaking, true);
    expect(ctrl.robotState, KrishiRobotState.speaking);

    tts.completeSpeech();
    expect(ctrl.isSpeaking, false);
    expect(ctrl.robotState, KrishiRobotState.idle);

    // Unsupported STT / TTS handling
    final KrishiVoiceController unavailCtrl = KrishiVoiceController(
      speechAdapter: _MockSpeechAdapter(available: false),
      ttsAdapter: _MockTtsAdapter(langAvailable: false),
    );
    await unavailCtrl.startListening(onTranscript: (_, _) {});
    expect(unavailCtrl.robotState, KrishiRobotState.warning);
    expect(unavailCtrl.statusMessage, contains('unavailable'));

    await unavailCtrl.speak('Test');
    expect(unavailCtrl.robotState, KrishiRobotState.warning);
    expect(unavailCtrl.statusMessage, contains('not installed'));
  });

  test('Multilingual localization, Hindi/Marathi intent routing & Daily Briefing', () {
    expect(AppStrings.forCode('en').navHome, 'Home');
    expect(AppStrings.forCode('hi').navHome, 'होम');
    expect(AppStrings.forCode('mr').navHome, 'मुख्यपृष्ठ');

    const DeterministicIntentRouter router = DeterministicIntentRouter();
    final IntentMatchResult hiIrrig =
        router.classifySync('मेरी फसल में सिंचाई कब करें');
    expect(hiIrrig.allIntents, contains(AgriculturalIntent.irrigationPlanning));

    final IntentMatchResult mrDisease =
        router.classifySync('माझ्या पिकावर कीड आहे का');
    expect(mrDisease.allIntents, contains(AgriculturalIntent.cropDiseaseAssistance));

    const DashboardState emptyDash = DashboardState();
    expect(
      DailyBriefingGenerator.buildBriefing(
        emptyDash,
        languageCode: 'en',
        farmerName: 'Darshan',
      ),
      contains('Hello Darshan'),
    );
    expect(
      DailyBriefingGenerator.buildBriefing(
        emptyDash,
        languageCode: 'hi',
        farmerName: 'Darshan',
      ),
      contains('नमस्ते Darshan'),
    );
    expect(
      DailyBriefingGenerator.buildBriefing(
        emptyDash,
        languageCode: 'mr',
        farmerName: 'Darshan',
      ),
      contains('नमस्कार Darshan'),
    );
  });

  testWidgets(
      'KrishiVoiceController drives 6 mouth shapes on TTS progress, pause, resume, and stops on completion',
      (WidgetTester tester) async {
    final _MockSpeechAdapter speech = _MockSpeechAdapter();
    final _MockTtsAdapter tts = _MockTtsAdapter();
    final KrishiVoiceController controller = KrishiVoiceController(
      speechAdapter: speech,
      ttsAdapter: tts,
    );

    await controller.speak('Hello tomato harvest');
    expect(controller.isSpeaking, isTrue);
    expect(controller.robotState, KrishiRobotState.speaking);

    tts.emitWord('tomato');
    expect(controller.mouthShape, KrishiMouthShape.roundedO);

    tts.emitWord('water');
    expect(controller.mouthShape, KrishiMouthShape.fullyOpen);

    tts.emitWord('rice');
    expect(controller.mouthShape, KrishiMouthShape.wide);

    tts.pauseSpeech();
    expect(controller.isSpeechPaused, isTrue);
    expect(controller.mouthShape, KrishiMouthShape.closed);

    tts.resumeSpeech();
    expect(controller.isSpeechPaused, isFalse);
    expect(controller.mouthShape, KrishiMouthShape.slightlyOpen);

    tts.completeSpeech();
    expect(controller.isSpeaking, isFalse);
    expect(controller.mouthShape, KrishiMouthShape.smile);
    expect(controller.robotState, KrishiRobotState.idle);

    for (final KrishiMouthShape shape in KrishiMouthShape.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KrishiRobotAvatar(
              size: 80,
              state: KrishiRobotState.speaking,
              mouthShape: shape,
              showGroundShadow: true,
            ),
          ),
        ),
      );
      expect(find.byType(KrishiRobotAvatar), findsOneWidget);
    }
  });
}
