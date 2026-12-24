# Interactive AI Robot & Voice Assistance (Phase 10)

- **Robot (`lib/features/ai_companion/presentation/widgets/krishi_robot_avatar.dart`):** Original white & agricultural-green `CustomPainter` companion with leaf sprout, expressive digital eyes, and 11 state-driven animations (`idle`, `greeting`, `listening`, `thinking`, `speaking`, `processingImage`, `executingAction`, `success`, `warning`, `error`, `offline`) respecting `MediaQuery.disableAnimationsOf`.
- **Voice Input & Output (`lib/features/ai_companion/presentation/voice_controller.dart`):** `KrishiVoiceController` using `speech_to_text ^7.5.0` and `flutter_tts ^4.2.5` for `en-IN`, `hi-IN`, and `mr-IN`, with explicit device availability checks, editable partial/final transcripts, replay/stop controls, and zero background continuous listening.
- **Daily Briefing (`daily_briefing_service.dart`):** Localized summary of real SQLite farms, active crops, and pending/overdue tasks.
