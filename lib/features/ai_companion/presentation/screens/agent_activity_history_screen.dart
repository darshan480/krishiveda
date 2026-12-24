import 'package:flutter/material.dart';

import '../../../../data/models/agent_model.dart';
import '../orchestrator_controller.dart';

/// Displays persisted SQLite AI Agent Activities, Approval History, and
/// Execution Logs for the authenticated user.
class AgentActivityHistoryScreen extends StatefulWidget {
  const AgentActivityHistoryScreen({
    super.key,
    required this.orchestratorController,
  });

  final OrchestratorController orchestratorController;

  @override
  State<AgentActivityHistoryScreen> createState() =>
      _AgentActivityHistoryScreenState();
}

class _AgentActivityHistoryScreenState
    extends State<AgentActivityHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.orchestratorController.loadHistory();
    });
  }

  String _fmt(DateTime dt) {
    final DateTime local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.orchestratorController,
      builder: (BuildContext context, _) {
        final List<AgentActivity> activities =
            widget.orchestratorController.activities;
        final List<AgentAction> actions =
            widget.orchestratorController.allActions;
        final List<AgentExecutionLog> logs = widget.orchestratorController.logs;

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('AI Agent Activity History'),
              bottom: const TabBar(
                tabs: <Tab>[
                  Tab(text: 'Activities'),
                  Tab(text: 'Approvals'),
                  Tab(text: 'Logs'),
                ],
              ),
            ),
            body: TabBarView(
              children: <Widget>[
                activities.isEmpty
                    ? const Center(
                        child: Text('No agent activities recorded yet.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: activities.length,
                        itemBuilder: (BuildContext context, int i) {
                          final AgentActivity a = activities[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const Icon(Icons.psychology_outlined),
                              title: Text(
                                '${a.agentId} • ${a.actionStatus}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${a.recommendation}\n${a.decisionSummary} • ${_fmt(a.executedAt)}',
                              ),
                              isThreeLine: true,
                              trailing: a.isOfflineGenerated
                                  ? const Chip(label: Text('Offline'))
                                  : null,
                            ),
                          );
                        },
                      ),
                actions.isEmpty
                    ? const Center(
                        child: Text('No approval requests recorded yet.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: actions.length,
                        itemBuilder: (BuildContext context, int i) {
                          final AgentAction act = actions[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: Icon(
                                act.actionStatus == 'executed'
                                    ? Icons.check_circle_outline
                                    : act.actionStatus == 'rejected'
                                        ? Icons.cancel_outlined
                                        : Icons.pending_actions_outlined,
                              ),
                              title: Text(
                                '${act.actionType} (${act.actionStatus})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Agent: ${act.agentId} • Created ${_fmt(act.createdAt)}'
                                '${act.errorMessage != null ? '\n${act.errorMessage}' : ''}',
                              ),
                            ),
                          );
                        },
                      ),
                logs.isEmpty
                    ? const Center(
                        child: Text('No execution logs recorded yet.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: logs.length,
                        itemBuilder: (BuildContext context, int i) {
                          final AgentExecutionLog log = logs[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Chip(
                                label: Text(log.logLevel.toUpperCase()),
                              ),
                              title: Text(log.message),
                              subtitle: Text(
                                '${log.agentId} • ${_fmt(log.loggedAt)}'
                                '${log.errorDetails != null ? '\n${log.errorDetails}' : ''}',
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}
