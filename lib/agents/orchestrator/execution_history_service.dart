import '../../data/models/agent_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_agent_audit_repository.dart';

/// Persists and queries orchestrator activities, recommendations, actions, and
/// step execution logs in SQLite with `owner_id` isolation.
class ExecutionHistoryService {
  const ExecutionHistoryService({
    required this.activityRepository,
    required this.auditRepository,
  });

  final AgentActivityRepository activityRepository;
  final AgentAuditRepository auditRepository;

  Future<void> recordOrchestrationRun({
    required AgentActivity activity,
    AgentRecommendation? recommendation,
    AgentAction? pendingAction,
    List<AgentExecutionLog> logs = const <AgentExecutionLog>[],
  }) async {
    await activityRepository.logActivity(activity);
    if (recommendation != null) {
      await auditRepository.saveRecommendation(recommendation);
    }
    if (pendingAction != null) {
      await auditRepository.saveAction(pendingAction);
    }
    for (final AgentExecutionLog log in logs) {
      await auditRepository.addExecutionLog(log);
    }
  }

  Future<List<AgentActivity>> getActivities(String ownerId) =>
      activityRepository.listByOwner(ownerId);

  Future<List<AgentRecommendation>> getRecommendations(String ownerId) =>
      auditRepository.listRecommendationsByOwner(ownerId);

  Future<List<AgentAction>> getActions(String ownerId) =>
      auditRepository.listActionsByOwner(ownerId);

  Future<List<AgentExecutionLog>> getLogs(
    String ownerId, {
    String? activityId,
    String? actionId,
  }) =>
      auditRepository.listExecutionLogs(
        ownerId,
        activityId: activityId,
        actionId: actionId,
      );
}
