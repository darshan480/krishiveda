import 'dart:convert';

import '../../data/models/agent_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_agent_audit_repository.dart';
import 'tool_registry.dart';

/// Outcome of approving, rejecting, or cancelling a pending [AgentAction].
class ApprovalOutcome {
  const ApprovalOutcome({
    required this.action,
    required this.status,
    this.toolResult,
    this.errorMessage,
  });

  final AgentAction action;
  final String status;
  final ToolResult? toolResult;
  final String? errorMessage;
}

/// Manages consequential [AgentAction] approvals, rejections, cancellations,
/// and SQLite-backed execution upon explicit user confirmation.
class ApprovalManager {
  const ApprovalManager({
    required this.auditRepository,
    required this.activityRepository,
    required this.toolExecutor,
  });

  final AgentAuditRepository auditRepository;
  final AgentActivityRepository activityRepository;
  final ToolExecutor toolExecutor;

  Future<AgentAction> requestApproval(AgentAction action) async {
    return auditRepository.saveAction(action);
  }

  Future<List<AgentAction>> listPendingApprovals(String ownerId) {
    return auditRepository.listActionsByOwner(
      ownerId,
      actionStatus: 'awaiting_approval',
    );
  }

  Future<List<AgentAction>> listApprovalHistory(String ownerId) {
    return auditRepository.listActionsByOwner(ownerId);
  }

  /// Approves [actionId] and executes its bound tool in SQLite.
  Future<ApprovalOutcome> approveAction({
    required String actionId,
    required String ownerId,
  }) async {
    final AgentAction? action = await auditRepository.findActionById(
      actionId,
      ownerId: ownerId,
    );
    if (action == null) {
      throw StateError('Action $actionId not found for owner $ownerId.');
    }
    if (action.actionStatus != 'awaiting_approval') {
      return ApprovalOutcome(
        action: action,
        status: action.actionStatus,
        errorMessage:
            'Action is already "${action.actionStatus}" and cannot be re-executed.',
      );
    }

    final Map<String, Object?> args = action.payloadJson == null
        ? <String, Object?>{}
        : (jsonDecode(action.payloadJson!) as Map<String, dynamic>)
            .cast<String, Object?>();

    final ToolResult toolResult = await toolExecutor.execute(
      toolName: action.actionType,
      ownerId: ownerId,
      args: args,
      userApproved: true,
    );

    final DateTime now = DateTime.now().toUtc();
    final String finalStatus = toolResult.success ? 'executed' : 'failed';
    final AgentAction updated = await auditRepository.updateActionStatus(
      actionId,
      ownerId: ownerId,
      actionStatus: finalStatus,
      executedAt: now,
      errorMessage: toolResult.errorMessage,
    );

    await auditRepository.addExecutionLog(
      AgentExecutionLog(
        ownerId: ownerId,
        agentId: action.agentId,
        actionId: action.id,
        logLevel: toolResult.success ? 'info' : 'error',
        message: toolResult.success
            ? 'User approved and executed ${action.actionType}: ${toolResult.message}'
            : 'User approved ${action.actionType} but execution failed.',
        errorDetails: toolResult.errorMessage,
      ),
    );

    await activityRepository.logActivity(
      AgentActivity(
        ownerId: ownerId,
        agentId: action.agentId,
        triggerType: 'user_approval',
        farmId: args['farmId'] as String?,
        cropRecordId: args['cropRecordId'] as String?,
        recommendation: toolResult.message ?? action.actionType,
        decisionSummary: toolResult.success
            ? 'Approved by user and executed ${action.actionType}.'
            : 'Approved by user; execution failed.',
        actionStatus: finalStatus,
        requiresUserApproval: true,
        errorMessage: toolResult.errorMessage,
      ),
    );

    return ApprovalOutcome(
      action: updated,
      status: finalStatus,
      toolResult: toolResult,
      errorMessage: toolResult.errorMessage,
    );
  }

  Future<ApprovalOutcome> rejectAction({
    required String actionId,
    required String ownerId,
    String reason = 'Rejected by user',
  }) async {
    return _setTerminalStatus(
      actionId: actionId,
      ownerId: ownerId,
      status: 'rejected',
      reason: reason,
    );
  }

  Future<ApprovalOutcome> cancelAction({
    required String actionId,
    required String ownerId,
    String reason = 'Cancelled',
  }) async {
    return _setTerminalStatus(
      actionId: actionId,
      ownerId: ownerId,
      status: 'cancelled',
      reason: reason,
    );
  }

  Future<ApprovalOutcome> _setTerminalStatus({
    required String actionId,
    required String ownerId,
    required String status,
    required String reason,
  }) async {
    final AgentAction updated = await auditRepository.updateActionStatus(
      actionId,
      ownerId: ownerId,
      actionStatus: status,
      errorMessage: reason,
    );
    await auditRepository.addExecutionLog(
      AgentExecutionLog(
        ownerId: ownerId,
        agentId: updated.agentId,
        actionId: updated.id,
        logLevel: 'info',
        message: 'Action ${updated.actionType} marked $status: $reason',
      ),
    );
    await activityRepository.logActivity(
      AgentActivity(
        ownerId: ownerId,
        agentId: updated.agentId,
        triggerType: 'user_approval',
        recommendation: 'Action ${updated.actionType} $status',
        decisionSummary: reason,
        actionStatus: status,
        requiresUserApproval: true,
      ),
    );
    return ApprovalOutcome(action: updated, status: status);
  }
}
