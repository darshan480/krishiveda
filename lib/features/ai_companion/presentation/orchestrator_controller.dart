import 'package:flutter/foundation.dart';

import '../../../agents/orchestrator/approval_manager.dart';
import '../../../agents/orchestrator/execution_history_service.dart';
import '../../../agents/orchestrator/master_ai_orchestrator.dart';
import '../../../core/ml/models/ml_prediction_models.dart';
import '../../../data/models/agent_model.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/dashboard_controller.dart';
import '../../profile/presentation/profile_controller.dart';

/// UI state controller connecting [KrishiAiTab] and [AgentActivityHistoryScreen]
/// to the UI-independent [MasterAiOrchestrator].
class OrchestratorController extends ChangeNotifier {
  OrchestratorController({
    required this.orchestrator,
    required this.approvalManager,
    required this.historyService,
    required this.authController,
    required this.profileController,
    required this.dashboardController,
  });

  final MasterAiOrchestrator orchestrator;
  final ApprovalManager approvalManager;
  final ExecutionHistoryService historyService;
  final AuthController authController;
  final ProfileController profileController;
  final DashboardController dashboardController;

  bool _isProcessing = false;
  OrchestrationResponse? _lastResponse;
  String? _lastExecutionMessage;
  String? _errorMessage;
  List<AgentAction> _pendingApprovals = <AgentAction>[];
  List<AgentActivity> _activities = <AgentActivity>[];
  List<AgentRecommendation> _recommendations = <AgentRecommendation>[];
  List<AgentAction> _allActions = <AgentAction>[];
  List<AgentExecutionLog> _logs = <AgentExecutionLog>[];

  bool get isProcessing => _isProcessing;
  OrchestrationResponse? get lastResponse => _lastResponse;
  String? get lastExecutionMessage => _lastExecutionMessage;
  String? get errorMessage => _errorMessage;
  List<AgentAction> get pendingApprovals => _pendingApprovals;
  List<AgentActivity> get activities => _activities;
  List<AgentRecommendation> get recommendations => _recommendations;
  List<AgentAction> get allActions => _allActions;
  List<AgentExecutionLog> get logs => _logs;

  Future<void> loadHistory() async {
    final String? uid = authController.state.activeUserId;
    if (uid == null) {
      return;
    }
    try {
      final List<dynamic> loaded = await Future.wait<dynamic>(<Future<dynamic>>[
        approvalManager.listPendingApprovals(uid),
        historyService.getActivities(uid),
        historyService.getRecommendations(uid),
        historyService.getActions(uid),
        historyService.getLogs(uid),
      ]);
      _pendingApprovals = loaded[0] as List<AgentAction>;
      _activities = loaded[1] as List<AgentActivity>;
      _recommendations = loaded[2] as List<AgentRecommendation>;
      _allActions = loaded[3] as List<AgentAction>;
      _logs = loaded[4] as List<AgentExecutionLog>;
      notifyListeners();
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
    }
  }

  Future<OrchestrationResponse?> submitDiseaseWorkflow({
    required String requestText,
    required DiseasePredictionResult diseasePrediction,
  }) async {
    final String? uid = authController.state.activeUserId;
    if (uid == null) return null;

    _isProcessing = true;
    _errorMessage = null;
    _lastExecutionMessage = null;
    notifyListeners();

    try {
      final OrchestrationResponse response =
          await orchestrator.handleUserRequest(
        userId: uid,
        activeRoleId: profileController.state.activeRole.id,
        requestText: requestText,
        isOffline: authController.state.isOfflineSession,
        farmId: dashboardController.state.selectedFarmId,
        localeCode: profileController.state.locale.languageCode,
        extraMetadata: <String, Object?>{
          'diseasePrediction': diseasePrediction,
        },
      );
      _lastResponse = response;
      await loadHistory();
      await dashboardController.loadDashboardData();
      _isProcessing = false;
      notifyListeners();
      return response;
    } catch (error) {
      _errorMessage = error.toString();
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  Future<OrchestrationResponse?> submitRequest(String requestText) async {
    final String? uid = authController.state.activeUserId;
    if (uid == null || requestText.trim().isEmpty) {
      return null;
    }
    _isProcessing = true;
    _errorMessage = null;
    _lastExecutionMessage = null;
    notifyListeners();

    try {
      final OrchestrationResponse response =
          await orchestrator.handleUserRequest(
        userId: uid,
        activeRoleId: profileController.state.activeRole.id,
        requestText: requestText.trim(),
        isOffline: authController.state.isOfflineSession,
        farmId: dashboardController.state.selectedFarmId,
        localeCode: profileController.state.locale.languageCode,
      );
      _lastResponse = response;
      await loadHistory();
      await dashboardController.loadDashboardData();
      _isProcessing = false;
      notifyListeners();
      return response;
    } catch (error) {
      _errorMessage = error.toString();
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  Future<ApprovalOutcome?> approveAction(String actionId) async {
    final String? uid = authController.state.activeUserId;
    if (uid == null) {
      return null;
    }
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final ApprovalOutcome outcome = await approvalManager.approveAction(
        actionId: actionId,
        ownerId: uid,
      );
      _lastExecutionMessage = outcome.toolResult?.message ??
          outcome.errorMessage ??
          'Action ${outcome.status}';
      await loadHistory();
      await dashboardController.loadDashboardData();
      _isProcessing = false;
      notifyListeners();
      return outcome;
    } catch (error) {
      _errorMessage = error.toString();
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  Future<ApprovalOutcome?> rejectAction(String actionId) async {
    final String? uid = authController.state.activeUserId;
    if (uid == null) {
      return null;
    }
    _isProcessing = true;
    notifyListeners();
    try {
      final ApprovalOutcome outcome = await approvalManager.rejectAction(
        actionId: actionId,
        ownerId: uid,
      );
      _lastExecutionMessage = 'Proposal rejected.';
      await loadHistory();
      await dashboardController.loadDashboardData();
      _isProcessing = false;
      notifyListeners();
      return outcome;
    } catch (error) {
      _errorMessage = error.toString();
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }
}
