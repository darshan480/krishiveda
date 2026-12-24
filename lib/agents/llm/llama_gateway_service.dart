import 'dart:convert';
import 'dart:io';

/// Exception thrown when the PC-hosted FastAPI/Ollama bridge is unreachable.
class LlamaUnavailableException implements Exception {
  const LlamaUnavailableException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LlamaToolProposal {
  const LlamaToolProposal({
    required this.toolName,
    this.args = const <String, Object?>{},
    this.requiresConfirmation = false,
  });

  final String toolName;
  final Map<String, Object?> args;
  final bool requiresConfirmation;
}

class LlamaNavigationProposal {
  const LlamaNavigationProposal({
    required this.routeId,
    this.params = const <String, Object?>{},
  });

  final String routeId;
  final Map<String, Object?> params;
}

class LlamaUnderstandResult {
  const LlamaUnderstandResult({
    required this.intent,
    required this.language,
    this.entities = const <String, Object?>{},
    this.proposedTools = const <LlamaToolProposal>[],
    this.navigation,
    this.followUpQuestion,
    this.directReply,
    required this.model,
    required this.latencyMs,
  });

  final String intent;
  final String language;
  final Map<String, Object?> entities;
  final List<LlamaToolProposal> proposedTools;
  final LlamaNavigationProposal? navigation;
  final String? followUpQuestion;
  final String? directReply;
  final String model;
  final int latencyMs;
}

class GoalStepProposal {
  const GoalStepProposal({
    required this.stepId,
    required this.agentId,
    required this.objective,
    this.toolName,
    this.args = const <String, Object?>{},
    this.dependsOn = const <String>[],
    this.requiresConfirmation = false,
  });

  final String stepId;
  final String agentId;
  final String objective;
  final String? toolName;
  final Map<String, Object?> args;
  final List<String> dependsOn;
  final bool requiresConfirmation;
}

class GoalPlanResult {
  const GoalPlanResult({
    required this.objectiveSummary,
    required this.language,
    this.isGeneralQuestion = false,
    this.missingInfo = const <String>[],
    this.steps = const <GoalStepProposal>[],
    this.navigation,
    this.directAnswer,
    required this.model,
    required this.latencyMs,
  });

  final String objectiveSummary;
  final String language;
  final bool isGeneralQuestion;
  final List<String> missingInfo;
  final List<GoalStepProposal> steps;
  final LlamaNavigationProposal? navigation;
  final String? directAnswer;
  final String model;
  final int latencyMs;
}

/// Gateway communicating with the authenticated FastAPI + Ollama Llama bridge.
/// Falls back cleanly with [LlamaUnavailableException] when offline/unreachable.
class LlamaGatewayService {
  LlamaGatewayService({
    String? baseUrl,
    String? apiToken,
    this.timeout = const Duration(seconds: 100),
  })  : baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'AI_BACKEND_URL',
                  defaultValue: 'http://127.0.0.1:8000',
                ))
            .replaceAll(RegExp(r'/$'), ''),
        apiToken = apiToken ??
            const String.fromEnvironment(
              'AI_BACKEND_TOKEN',
              defaultValue: 'krishiveda-local-dev-token',
            );

  final String baseUrl;
  final String apiToken;
  final Duration timeout;

  bool get isConfigured => baseUrl.isNotEmpty && apiToken.isNotEmpty;

  Future<LlamaUnderstandResult> understand({
    required String ownerId,
    required String message,
    required String localeCode,
    required String localDateIso,
    Map<String, Object?> farmContextSummary = const <String, Object?>{},
    List<Map<String, String>> history = const <Map<String, String>>[],
  }) async {
    final Map<String, dynamic> json = await _postJson(
      '/ai/understand',
      <String, Object?>{
        'owner_id': ownerId,
        'message': message,
        'locale_code': localeCode,
        'local_date_iso': localDateIso,
        'farm_context_summary': farmContextSummary,
        'history': history,
      },
    );

    final List<LlamaToolProposal> tools = <LlamaToolProposal>[];
    final dynamic rawTools = json['proposed_tools'];
    if (rawTools is List) {
      for (final dynamic t in rawTools) {
        if (t is Map<String, dynamic>) {
          tools.add(
            LlamaToolProposal(
              toolName: (t['tool_name'] as String?) ?? '',
              args: (t['args'] as Map<String, dynamic>?)
                      ?.cast<String, Object?>() ??
                  const <String, Object?>{},
              requiresConfirmation:
                  (t['requires_confirmation'] as bool?) ?? false,
            ),
          );
        }
      }
    }

    LlamaNavigationProposal? nav;
    final dynamic rawNav = json['navigation'];
    if (rawNav is Map<String, dynamic> && rawNav['route_id'] is String) {
      nav = LlamaNavigationProposal(
        routeId: rawNav['route_id'] as String,
        params:
            (rawNav['params'] as Map<String, dynamic>?)?.cast<String, Object?>() ??
                const <String, Object?>{},
      );
    }

    return LlamaUnderstandResult(
      intent: (json['intent'] as String?) ?? 'unknown',
      language: (json['language'] as String?) ?? localeCode,
      entities:
          (json['entities'] as Map<String, dynamic>?)?.cast<String, Object?>() ??
              const <String, Object?>{},
      proposedTools: tools,
      navigation: nav,
      followUpQuestion: json['follow_up_question'] as String?,
      directReply: json['direct_reply'] as String?,
      model: (json['model'] as String?) ?? 'llama3.2:3b',
      latencyMs: (json['latency_ms'] as int?) ?? 0,
    );
  }

  Future<GoalPlanResult> planGoal({
    required String ownerId,
    required String goalText,
    required String localeCode,
    required String localDateIso,
    Map<String, Object?> farmContextSummary = const <String, Object?>{},
    List<String> farmerMemory = const <String>[],
    List<Map<String, String>> history = const <Map<String, String>>[],
  }) async {
    final Map<String, dynamic> json = await _postJson(
      '/ai/plan_goal',
      <String, Object?>{
        'owner_id': ownerId,
        'goal_text': goalText,
        'locale_code': localeCode,
        'local_date_iso': localDateIso,
        'farm_context_summary': farmContextSummary,
        'farmer_memory': farmerMemory,
        'history': history,
      },
    );
    return _parseGoalPlan(json, localeCode);
  }

  Future<GoalPlanResult> replanGoal({
    required String ownerId,
    required String goalText,
    required String failedStepId,
    String? failedTool,
    required String errorMessage,
    List<Map<String, Object?>> completedResults = const <Map<String, Object?>>[],
    required String localeCode,
  }) async {
    final Map<String, dynamic> json = await _postJson(
      '/ai/replan_goal',
      <String, Object?>{
        'owner_id': ownerId,
        'goal_text': goalText,
        'failed_step_id': failedStepId,
        'failed_tool': failedTool,
        'error_message': errorMessage,
        'completed_results': completedResults,
        'locale_code': localeCode,
      },
    );
    return _parseGoalPlan(json, localeCode);
  }

  GoalPlanResult _parseGoalPlan(Map<String, dynamic> json, String localeCode) {
    final List<GoalStepProposal> steps = <GoalStepProposal>[];
    final dynamic rawSteps = json['steps'];
    if (rawSteps is List) {
      for (final dynamic s in rawSteps) {
        if (s is Map<String, dynamic>) {
          steps.add(
            GoalStepProposal(
              stepId: (s['step_id'] as String?) ?? 's${steps.length + 1}',
              agentId: (s['agent_id'] as String?) ?? 'farm_operations',
              objective: (s['objective'] as String?) ?? '',
              toolName: s['tool_name'] as String?,
              args: (s['args'] as Map<String, dynamic>?)
                      ?.cast<String, Object?>() ??
                  const <String, Object?>{},
              dependsOn: (s['depends_on'] as List<dynamic>?)
                      ?.map((dynamic d) => d.toString())
                      .toList() ??
                  const <String>[],
              requiresConfirmation:
                  (s['requires_confirmation'] as bool?) ?? false,
            ),
          );
        }
      }
    }

    LlamaNavigationProposal? nav;
    final dynamic rawNav = json['navigation'];
    if (rawNav is Map<String, dynamic> && rawNav['route_id'] is String) {
      nav = LlamaNavigationProposal(
        routeId: rawNav['route_id'] as String,
        params:
            (rawNav['params'] as Map<String, dynamic>?)?.cast<String, Object?>() ??
                const <String, Object?>{},
      );
    }

    return GoalPlanResult(
      objectiveSummary: (json['objective_summary'] as String?) ?? '',
      language: (json['language'] as String?) ?? localeCode,
      isGeneralQuestion: (json['is_general_question'] as bool?) ?? false,
      missingInfo: (json['missing_info'] as List<dynamic>?)
              ?.map((dynamic m) => m.toString())
              .toList() ??
          const <String>[],
      steps: steps,
      navigation: nav,
      directAnswer: json['direct_answer'] as String?,
      model: (json['model'] as String?) ?? 'llama3.2:3b',
      latencyMs: (json['latency_ms'] as int?) ?? 0,
    );
  }

  Future<String> synthesize({
    required String ownerId,
    required String userMessage,
    required String localeCode,
    required String intent,
    required List<Map<String, Object?>> toolResults,
    List<Map<String, String>> history = const <Map<String, String>>[],
  }) async {
    final Map<String, dynamic> json = await _postJson(
      '/ai/synthesize',
      <String, Object?>{
        'owner_id': ownerId,
        'user_message': userMessage,
        'locale_code': localeCode,
        'intent': intent,
        'tool_results': toolResults,
        'history': history,
      },
    );
    return (json['reply'] as String?) ?? '';
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, Object?> body,
  ) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final Uri uri = Uri.parse('$baseUrl$path');
      final HttpClientRequest req = await client.postUrl(uri).timeout(timeout);
      req.headers.contentType = ContentType.json;
      req.headers.set('Authorization', 'Bearer $apiToken');
      req.write(jsonEncode(body));
      final HttpClientResponse res = await req.close().timeout(timeout);
      final String raw = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        throw LlamaUnavailableException(
          'AI backend returned HTTP ${res.statusCode}.',
        );
      }
      return jsonDecode(raw) as Map<String, dynamic>;
    } on LlamaUnavailableException {
      rethrow;
    } catch (err) {
      throw LlamaUnavailableException(
        'Llama AI server unreachable ($err). Falling back to offline agents.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
