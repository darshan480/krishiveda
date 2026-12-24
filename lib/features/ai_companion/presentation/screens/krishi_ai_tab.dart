import 'package:flutter/material.dart';

import '../../../../agents/base/agent_interface.dart';
import '../../../../agents/orchestrator/conflict_resolver.dart';
import '../../../../agents/orchestrator/execution_plan.dart';
import '../../../../agents/orchestrator/master_ai_orchestrator.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../../../data/models/agent_model.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../crop/presentation/screens/crop_disease_detection_screen.dart';
import '../../../crop/presentation/screens/crop_recommendation_screen.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../domain/ai_companion_gateway.dart';
import '../daily_briefing_service.dart';
import '../orchestrator_controller.dart';
import '../voice_controller.dart';
import '../widgets/krishi_robot_avatar.dart';
import 'agent_activity_history_screen.dart';

class _ChatEntry {
  const _ChatEntry({
    required this.text,
    required this.isUser,
    this.isSystemNotice = false,
  });

  final String text;
  final bool isUser;
  final bool isSystemNotice;
}

/// KRISHI AI companion interface connected to [OrchestratorController] /
/// [MasterAiOrchestrator] when provided, with honest fallback otherwise.
class KrishiAiTab extends StatefulWidget {
  const KrishiAiTab({
    super.key,
    required this.authController,
    required this.profileController,
    required this.dashboardController,
    this.orchestratorController,
    this.voiceController,
    this.aiGateway = const UnconnectedAiCompanionGateway(),
  });

  final AuthController authController;
  final ProfileController profileController;
  final DashboardController dashboardController;
  final OrchestratorController? orchestratorController;
  final KrishiVoiceController? voiceController;
  final AiCompanionGateway aiGateway;

  @override
  State<KrishiAiTab> createState() => _KrishiAiTabState();
}

class _KrishiAiTabState extends State<KrishiAiTab> {
  final TextEditingController _inputController = TextEditingController();
  final List<_ChatEntry> _messages = <_ChatEntry>[];
  late final KrishiVoiceController _voice;
  bool _ownsVoice = false;
  bool _sending = false;

  static const List<String> _suggestedQuestions = <String>[
    'Recommend crops for my farm.',
    'Suggest crop rotation.',
    'Should I irrigate my crops today?',
    'Analyze my farming expenses.',
    'How can I utilize my agricultural waste?',
    'Prepare today\'s farming tasks.',
    'Help me plan my harvest.',
    'Find suitable buyers for my produce.',
  ];

  static const List<(String, String, IconData)> _agentCapabilities =
      <(String, String, IconData)>[
    (
      'Crop Intelligence Agent',
      'Crop rotation, growth stage tracking, disease screening & harvest estimates.',
      Icons.eco_outlined,
    ),
    (
      'Weather & Water Agent',
      'Weather risk alerts, smart irrigation scheduling & water conservation.',
      Icons.water_drop_outlined,
    ),
    (
      'Market & Trade Agent',
      'Mandi price monitoring, buyer-seller matching & cold storage options.',
      Icons.trending_up_rounded,
    ),
    (
      'Finance & Risk Agent',
      'Loan affordability, government schemes, crop insurance & profit analysis.',
      Icons.account_balance_outlined,
    ),
    (
      'Resource & Sustainability Agent',
      'Waste-to-Wealth composting/biomass/biogas matching & resource optimization.',
      Icons.recycling_rounded,
    ),
    (
      'Farm Operations Agent',
      'Daily task scheduling, worker coordination & proactive reminders.',
      Icons.task_alt_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.voiceController != null) {
      _voice = widget.voiceController!;
    } else {
      _voice = KrishiVoiceController();
      _ownsVoice = true;
    }
    _voice.setLanguageCode(widget.profileController.state.locale.languageCode);
    _voice.setOfflineMode(widget.authController.state.isOfflineSession);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.orchestratorController?.loadHistory();
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    if (_ownsVoice) {
      _voice.dispose();
    }
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final String query = (preset ?? _inputController.text).trim();
    if (query.isEmpty || _sending) return;
    _voice.setLanguageCode(widget.profileController.state.locale.languageCode);
    _voice.setOfflineMode(widget.authController.state.isOfflineSession);
    if (preset == null) _inputController.clear();

    setState(() {
      _messages.add(_ChatEntry(text: query, isUser: true));
      _sending = true;
    });
    _voice.setRobotState(KrishiRobotState.thinking);

    final OrchestratorController? ctrl = widget.orchestratorController;
    if (ctrl != null) {
      final OrchestrationResponse? response = await ctrl.submitRequest(query);
      if (!mounted) return;
      setState(() {
        if (response != null) {
          _messages.add(_ChatEntry(text: response.summary, isUser: false));
          _voice.setRobotState(
            response.missingDataFields.isNotEmpty
                ? KrishiRobotState.warning
                : KrishiRobotState.success,
          );
          if (_voice.autoSpeak) {
            _voice.speak(response.summary);
          }
        } else {
          _messages.add(
            _ChatEntry(
              text: ctrl.errorMessage ?? 'Orchestrator request failed.',
              isUser: false,
              isSystemNotice: true,
            ),
          );
          _voice.setRobotState(KrishiRobotState.error);
        }
        _sending = false;
      });
      return;
    }

    if (!widget.aiGateway.isConnected) {
      setState(() {
        _messages.add(
          const _ChatEntry(
            text:
                'AI Orchestrator (owned by Archana) is not connected in this build yet. Your question was not sent to a simulated bot.',
            isUser: false,
            isSystemNotice: true,
          ),
        );
        _sending = false;
      });
      return;
    }

    try {
      final AgentResult result = await widget.aiGateway.sendQuery(
        query: query,
        context: AgentContext(
          requestId: UuidGenerator.v4(),
          activeRoleIds: <String>[widget.profileController.state.activeRole.id],
          isOffline: widget.authController.state.isOfflineSession,
          localeCode: widget.profileController.state.locale.languageCode,
        ),
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatEntry(text: result.summary, isUser: false));
        _sending = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatEntry(
            text: 'Unable to reach AI Orchestrator: $error',
            isUser: false,
            isSystemNotice: true,
          ),
        );
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OrchestratorController? orchestratorCtrl =
        widget.orchestratorController;
    final Listenable listenable = Listenable.merge(<Listenable>[
      widget.dashboardController,
      _voice,
      ?orchestratorCtrl,
    ]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) {
        final List<AgentActivity> activities =
            widget.dashboardController.state.recentActivities;
        final OrchestrationResponse? lastResp = orchestratorCtrl?.lastResponse;
        final List<AgentAction> pendingApprovals =
            orchestratorCtrl?.pendingApprovals ?? const <AgentAction>[];

        return Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              KrishiRobotAvatar(
                                size: 64,
                                state: _voice.robotState,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'KRISHI AI Companion',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      orchestratorCtrl != null
                                          ? 'State: ${_voice.robotState.name} • ${widget.authController.state.isOfflineSession ? 'Offline Ready' : 'Online + Offline'}'
                                          : (widget.aiGateway.isConnected
                                              ? 'Connected to Master AI Orchestrator'
                                              : 'Awaiting AI Orchestrator integration (Archana)'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              if (orchestratorCtrl != null)
                                IconButton(
                                  tooltip: 'Agent Activity History',
                                  icon: const Icon(Icons.history_rounded),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AgentActivityHistoryScreen(
                                          orchestratorController: orchestratorCtrl,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              SegmentedButton<String>(
                                segments: const <ButtonSegment<String>>[
                                  ButtonSegment<String>(value: 'en', label: Text('EN')),
                                  ButtonSegment<String>(value: 'hi', label: Text('हि')),
                                  ButtonSegment<String>(value: 'mr', label: Text('म')),
                                ],
                                selected: <String>{_voice.languageCode},
                                onSelectionChanged: (Set<String> val) {
                                  final String code = val.first;
                                  _voice.setLanguageCode(code);
                                  widget.profileController.updatePreferences(
                                    preferredLocale: code,
                                  );
                                },
                              ),
                              FilterChip(
                                label: Text(AppStrings.of(context).autoSpeakLabel),
                                selected: _voice.autoSpeak,
                                onSelected: _voice.setAutoSpeak,
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.record_voice_over_outlined, size: 16),
                                label: Text(AppStrings.of(context).speakBriefing),
                                onPressed: () {
                                  final String brief = DailyBriefingGenerator.buildBriefing(
                                    widget.dashboardController.state,
                                    languageCode: _voice.languageCode,
                                    farmerName: widget.profileController.state.user?.fullName,
                                  );
                                  _voice.speak(brief);
                                },
                              ),
                              if (_voice.isSpeaking)
                                ActionChip(
                                  avatar: const Icon(Icons.stop_circle_outlined, size: 16),
                                  label: const Text('Stop Voice'),
                                  onPressed: _voice.stopSpeaking,
                                )
                              else if (_voice.lastSpokenText.isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(Icons.replay_rounded, size: 16),
                                  label: Text(AppStrings.of(context).replayVoice),
                                  onPressed: _voice.replayLast,
                                ),
                            ],
                          ),
                          if (_voice.statusMessage != null) ...<Widget>[
                            const SizedBox(height: 8),
                            Text(
                              _voice.statusMessage!,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.tertiary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Suggested Questions',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _suggestedQuestions.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (BuildContext context, int i) {
                        final String q = _suggestedQuestions[i];
                        return ActionChip(
                          label: Text(q),
                          onPressed: () => _send(q),
                        );
                      },
                    ),
                  ),
                  if (_messages.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    ..._messages.map(
                      (_ChatEntry m) => Align(
                        alignment: m.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 320),
                          decoration: BoxDecoration(
                            color: m.isUser
                                ? colorScheme.primaryContainer
                                : m.isSystemNotice
                                    ? colorScheme.tertiaryContainer
                                    : colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(m.text),
                        ),
                      ),
                    ),
                  ],
                  if (lastResp != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      color: colorScheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Execution Plan (${lastResp.plan.status.value})',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Intent: ${lastResp.plan.intentResult.primaryIntent.id} • '
                              'Agents: ${lastResp.plan.selectedAgents.isEmpty ? 'None' : lastResp.plan.selectedAgents.map((AgentDomain d) => d.name).join(', ')}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            ...lastResp.plan.steps.map(
                              (ExecutionStep s) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '${s.stepIndex + 1}. ${s.title} [${s.status.value}]',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ),
                            for (final AgentResult res in lastResp.agentResults)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '${res.domain.name} (${res.isOfflineGenerated ? 'Offline' : 'Online'})',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (res.contributingFactors.isNotEmpty)
                                      Text(
                                        res.contributingFactors.join(' • '),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    if (res.disclaimer != null)
                                      Text(
                                        res.disclaimer!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            if (lastResp.missingDataFields.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                'Missing context: ${lastResp.missingDataFields.join(', ')}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.tertiary,
                                ),
                              ),
                            ],
                            for (final ConflictResolutionNote note
                                in lastResp.conflictNotes)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Conflict resolved (${note.conflictCode}): ${note.resolution}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (pendingApprovals.isNotEmpty &&
                      orchestratorCtrl != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      'Pending User Approvals (${pendingApprovals.length})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    ...pendingApprovals.map(
                      (AgentAction action) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        color: colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Approval Required: ${action.actionType}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Agent: ${action.agentId}'),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  FilledButton.icon(
                                    onPressed: orchestratorCtrl.isProcessing
                                        ? null
                                        : () => orchestratorCtrl
                                            .approveAction(action.id),
                                    icon: const Icon(Icons.check_rounded),
                                    label: const Text('Approve & Execute'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: orchestratorCtrl.isProcessing
                                        ? null
                                        : () => orchestratorCtrl
                                            .rejectAction(action.id),
                                    child: const Text('Reject'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (orchestratorCtrl?.lastExecutionMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Card(
                      color: colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(orchestratorCtrl!.lastExecutionMessage!),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    '6 Specialized Autonomous Agents',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ..._agentCapabilities.map(
                    ((String, String, IconData) cap) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: colorScheme.primaryContainer,
                          child: Icon(cap.$3, color: colorScheme.primary),
                        ),
                        title: Text(
                          cap.$1,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(cap.$2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Agent Activity Log (${activities.length})',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (orchestratorCtrl != null)
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AgentActivityHistoryScreen(
                                  orchestratorController: orchestratorCtrl,
                                ),
                              ),
                            );
                          },
                          child: const Text('Full History'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (activities.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'No agent activity recorded in SQLite yet.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    )
                  else
                    ...activities.map(
                      (AgentActivity a) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.history_rounded),
                          title: Text(a.agentId),
                          subtitle: Text(a.recommendation),
                          trailing: Chip(label: Text(a.actionStatus)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    tooltip: 'Attach Leaf Photo (Disease Detection)',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CropDiseaseDetectionScreen(
                            dashboardController: widget.dashboardController,
                            orchestratorController: orchestratorCtrl,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_a_photo_outlined),
                  ),
                  if (orchestratorCtrl != null)
                    IconButton(
                      tooltip: 'ML Crop Recommendation',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CropRecommendationScreen(
                              dashboardController: widget.dashboardController,
                              farmContextService: orchestratorCtrl
                                  .orchestrator.farmContextService,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.auto_graph_rounded),
                    ),
                  IconButton(
                    tooltip: _voice.isListening
                        ? AppStrings.of(context).stopListening
                        : AppStrings.of(context).tapToSpeak,
                    color: _voice.isListening ? colorScheme.error : null,
                    onPressed: () async {
                      if (_voice.isListening) {
                        await _voice.stopListening();
                      } else {
                        await _voice.startListening(
                          onTranscript: (String text, bool isFinal) {
                            _inputController.text = text;
                            _inputController.selection =
                                TextSelection.fromPosition(
                              TextPosition(offset: text.length),
                            );
                          },
                        );
                      }
                    },
                    icon: Icon(
                      _voice.isListening
                          ? Icons.mic_rounded
                          : Icons.mic_none_rounded,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: AppStrings.of(context).askHint,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
