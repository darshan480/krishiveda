import 'package:flutter/material.dart';

import '../../../../agents/orchestrator/master_ai_orchestrator.dart';
import '../../../../app/navigation/ai_navigation_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../orchestrator_controller.dart';
import '../voice_controller.dart';
import 'krishi_robot_avatar.dart';

/// Compact Tap-to-Talk voice interaction panel launched directly from the
/// floating KRISHI AI robot, wired to [KrishiVoiceController] and
/// [OrchestratorController].
class KrishiVoiceOverlaySheet extends StatefulWidget {
  const KrishiVoiceOverlaySheet({
    super.key,
    required this.authController,
    required this.profileController,
    required this.onOpenFullChat,
    this.orchestratorController,
    this.dashboardController,
    this.marketplaceRepository,
    this.financeRepository,
    this.servicesRepository,
    this.voiceController,
    this.autoStartListening = true,
  });

  final AuthController authController;
  final ProfileController profileController;
  final VoidCallback onOpenFullChat;
  final OrchestratorController? orchestratorController;
  final DashboardController? dashboardController;
  final SqliteMarketplaceRepository? marketplaceRepository;
  final FinanceRepository? financeRepository;
  final SqliteServicesRepository? servicesRepository;
  final KrishiVoiceController? voiceController;
  final bool autoStartListening;

  @override
  State<KrishiVoiceOverlaySheet> createState() =>
      _KrishiVoiceOverlaySheetState();
}

class _KrishiVoiceOverlaySheetState extends State<KrishiVoiceOverlaySheet> {
  late final KrishiVoiceController _voice;
  late final bool _ownsVoiceController;
  final TextEditingController _textController = TextEditingController();

  bool _showKeyboard = false;
  bool _isSubmitting = false;
  String _recognizedText = '';
  String _aiResponseText = '';
  OrchestrationResponse? _lastOrchestration;
  KrishiRobotState? _overrideState;

  @override
  void initState() {
    super.initState();
    _ownsVoiceController = widget.voiceController == null;
    _voice = widget.voiceController ?? KrishiVoiceController();

    final String localeCode = widget.profileController.state.locale.languageCode;
    _voice.setLanguageCode(localeCode);
    _voice.setOfflineMode(widget.authController.state.isOfflineSession);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() => _overrideState = KrishiRobotState.greeting);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _overrideState = null);
      if (widget.autoStartListening) {
        await _startListening();
      }
    });
  }

  @override
  void dispose() {
    _voice.stopListening();
    _voice.stopSpeaking();
    if (_ownsVoiceController) {
      _voice.dispose();
    }
    _textController.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (_isSubmitting) return;
    setState(() => _overrideState = null);
    await _voice.startListening(
      onTranscript: (String text, bool isFinal) {
        if (!mounted) return;
        setState(() => _recognizedText = text);
        if (isFinal && text.trim().isNotEmpty) {
          _submitQuery(text.trim());
        }
      },
    );
  }

  Future<void> _submitQuery(String query) async {
    if (_isSubmitting || query.trim().isEmpty) return;
    _voice.setLanguageCode(widget.profileController.state.locale.languageCode);
    _voice.setOfflineMode(widget.authController.state.isOfflineSession);

    await _voice.stopListening();
    setState(() {
      _isSubmitting = true;
      _recognizedText = query.trim();
      _overrideState = KrishiRobotState.thinking;
    });

    final OrchestratorController? controller = widget.orchestratorController;
    if (controller == null) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _overrideState = KrishiRobotState.warning;
        _aiResponseText =
            'Master AI Orchestrator is not connected in this view.';
      });
      return;
    }

    final OrchestrationResponse? res = await controller.submitRequest(query);
    if (!mounted) return;

    if (res == null) {
      setState(() {
        _isSubmitting = false;
        _overrideState = KrishiRobotState.error;
        _aiResponseText =
            controller.errorMessage ?? 'Could not process request. Please retry.';
      });
      return;
    }

    setState(() {
      _isSubmitting = false;
      _lastOrchestration = res;
      _aiResponseText = res.summary;
      _overrideState = KrishiRobotState.success;
    });

    if (_voice.autoSpeak && res.summary.trim().isNotEmpty) {
      setState(() => _overrideState = null);
      await _voice.speak(res.summary);
    }

    // Workflow 5: Allowlisted AI-controlled navigation with Back restoration
    if (res.requestedNavigationRoute != null &&
        widget.dashboardController != null &&
        mounted) {
      await _voice.stopListening();
      if (!mounted) return;
      await AiNavigationService.openScreen(
        context: context,
        routeId: res.requestedNavigationRoute!,
        dashboardController: widget.dashboardController!,
        orchestratorController: widget.orchestratorController,
        marketplaceRepository: widget.marketplaceRepository,
        financeRepository: widget.financeRepository,
        servicesRepository: widget.servicesRepository,
        params: res.requestedNavigationParams,
      );
    }
  }

  KrishiRobotState get _effectiveState {
    if (_voice.isSpeaking) return KrishiRobotState.speaking;
    if (_voice.isListening) return KrishiRobotState.listening;
    if (_overrideState != null) return _overrideState!;
    return _voice.robotState;
  }

  String _statusLabel(KrishiRobotState state) {
    return switch (state) {
      KrishiRobotState.greeting => 'Hello! Ready to help',
      KrishiRobotState.listening => 'Listening...',
      KrishiRobotState.thinking => 'Thinking...',
      KrishiRobotState.speaking =>
        _voice.isSpeechPaused ? 'Speech paused' : 'Speaking...',
      KrishiRobotState.success => 'Response ready',
      KrishiRobotState.error => 'Error — tap Retry or Mic',
      KrishiRobotState.warning => 'Check voice setup or use keyboard',
      KrishiRobotState.offline => 'Offline AI ready',
      _ => 'Tap mic to speak',
    };
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surfaceBg = isDark ? AppColors.darkCard : AppColors.cardBackground;
    final Color secondaryBg =
        isDark ? AppColors.darkBackground : AppColors.secondaryBackground;
    final Color borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return ListenableBuilder(
      listenable: _voice,
      builder: (BuildContext context, _) {
        final KrishiRobotState activeState = _effectiveState;
        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: surfaceBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border(top: BorderSide(color: borderColor)),
            ),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _languageSelector(),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenFullChat();
                        },
                        icon: const Icon(Icons.forum_outlined, size: 17),
                        label: const Text('Full Chat'),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  KrishiRobotAvatar(
                    size: 112,
                    state: activeState,
                    mouthShape: _voice.mouthShape,
                    soundLevel: _voice.soundLevel,
                    showGroundShadow: true,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkMint : AppColors.lightMint,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      _statusLabel(activeState),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                  if (_voice.statusMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      _voice.statusMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                  if (_recognizedText.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        'You: $_recognizedText',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (_aiResponseText.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkMint : AppColors.lightMint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        _aiResponseText,
                        style: const TextStyle(fontSize: 13.5, height: 1.35),
                      ),
                    ),
                  ],
                  if (_lastOrchestration?.pendingAction != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        FilledButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () async {
                                  final actionId =
                                      _lastOrchestration!.pendingAction!.id;
                                  setState(() => _isSubmitting = true);
                                  final outcome = await widget
                                      .orchestratorController!
                                      .approveAction(actionId);
                                  if (!mounted) return;
                                  final String msg =
                                      outcome?.toolResult?.message ??
                                          'Confirmed and saved.';
                                  setState(() {
                                    _isSubmitting = false;
                                    _lastOrchestration = null;
                                    _aiResponseText = msg;
                                    _overrideState = KrishiRobotState.success;
                                  });
                                  if (_voice.autoSpeak) {
                                    await _voice.speak(msg);
                                  }
                                },
                          icon: const Icon(Icons.check_circle_outline, size: 17),
                          label: const Text('Confirm & Save'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _lastOrchestration = null;
                              _aiResponseText = 'Cancelled.';
                            });
                          },
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ],
                  if (_showKeyboard) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (String v) {
                              _submitQuery(v);
                              _textController.clear();
                            },
                            decoration: const InputDecoration(
                              hintText: 'Ask KRISHI AI...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  final String q = _textController.text;
                                  _textController.clear();
                                  _submitQuery(q);
                                },
                          child: const Text('Send'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : (_voice.isListening
                                ? _voice.stopListening
                                : _startListening),
                        icon: Icon(
                          _voice.isListening
                              ? Icons.mic_off_rounded
                              : Icons.mic_rounded,
                        ),
                        label: Text(_voice.isListening ? 'Stop Mic' : 'Speak'),
                      ),
                      if (_voice.isSpeaking)
                        OutlinedButton.icon(
                          onPressed: _voice.stopSpeaking,
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: const Text('Stop Speaking'),
                        ),
                      if (_aiResponseText.isNotEmpty && !_voice.isSpeaking)
                        OutlinedButton.icon(
                          onPressed: _voice.replayLast,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Replay'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _showKeyboard = !_showKeyboard),
                        icon: const Icon(Icons.keyboard_outlined),
                        label: Text(_showKeyboard ? 'Hide Keys' : 'Type'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _languageSelector() {
    return SegmentedButton<String>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      segments: const <ButtonSegment<String>>[
        ButtonSegment<String>(value: 'en', label: Text('EN')),
        ButtonSegment<String>(value: 'hi', label: Text('HI')),
        ButtonSegment<String>(value: 'mr', label: Text('MR')),
      ],
      selected: <String>{_voice.languageCode},
      onSelectionChanged: (Set<String> selection) {
        final String code = selection.first;
        _voice.setLanguageCode(code);
      },
    );
  }
}
