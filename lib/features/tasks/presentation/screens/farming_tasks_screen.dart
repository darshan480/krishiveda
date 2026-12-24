import 'package:flutter/material.dart';

import '../../../../data/models/farm_model.dart';
import '../../../../data/models/task_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Daily farming task manager supporting Today, Upcoming, Overdue, Completed,
/// and Archived views with local SQLite persistence.
class FarmingTasksScreen extends StatefulWidget {
  const FarmingTasksScreen({
    super.key,
    required this.dashboardController,
  });

  final DashboardController dashboardController;

  @override
  State<FarmingTasksScreen> createState() => _FarmingTasksScreenState();
}

class _FarmingTasksScreenState extends State<FarmingTasksScreen> {
  static const List<String> _categories = <String>[
    'irrigation',
    'fertilization',
    'crop_inspection',
    'disease_monitoring',
    'harvesting',
    'soil_testing',
    'equipment_maintenance',
    'other',
  ];

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _fmtDate(DateTime dt) {
    final DateTime local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  Future<void> _showTaskDialog({FarmingTask? existing}) async {
    final DashboardState state = widget.dashboardController.state;
    if (state.activeFarms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a farm before adding tasks.')),
      );
      return;
    }

    final TextEditingController titleCtrl =
        TextEditingController(text: existing?.title ?? '');
    final TextEditingController descCtrl =
        TextEditingController(text: existing?.description ?? '');
    String farmId = existing?.farmId ??
        state.selectedFarmId ??
        state.activeFarms.first.id;
    String category = existing?.category ?? 'irrigation';
    if (!_categories.contains(category)) {
      category = 'other';
    }
    TaskPriority priority = existing?.priority ?? TaskPriority.medium;
    DateTime dueAt = existing?.dueAt.toLocal() ?? DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setLocal) {
          return AlertDialog(
            title: Text(existing == null ? 'Add Farming Task' : 'Edit Task'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: farmId,
                    decoration: const InputDecoration(labelText: 'Farm *'),
                    items: state.activeFarms
                        .map(
                          (Farm f) => DropdownMenuItem<String>(
                            value: f.id,
                            child: Text(f.name),
                          ),
                        )
                        .toList(),
                    onChanged: existing != null
                        ? null
                        : (String? v) {
                            if (v != null) setLocal(() => farmId = v);
                          },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Task Title *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map(
                          (String c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c.replaceAll('_', ' ').toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) setLocal(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: TaskPriority.values
                        .map(
                          (TaskPriority p) => DropdownMenuItem<TaskPriority>(
                            value: p,
                            child: Text(p.value.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (TaskPriority? v) {
                      if (v != null) setLocal(() => priority = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final DateTime? picked = await showDatePicker(
                        context: ctx,
                        initialDate: dueAt,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setLocal(() => dueAt = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text('Due: ${_fmtDate(dueAt)}'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final String? uid = widget
                      .dashboardController.authController.state.activeUserId;
                  if (uid == null || titleCtrl.text.trim().isEmpty) {
                    return;
                  }
                  if (existing == null) {
                    await widget.dashboardController.createTask(
                      FarmingTask(
                        ownerId: uid,
                        farmId: farmId,
                        title: titleCtrl.text.trim(),
                        description: descCtrl.text.trim().isEmpty
                            ? null
                            : descCtrl.text.trim(),
                        category: category,
                        priority: priority,
                        dueAt: dueAt,
                        isAgentSuggested: false,
                      ),
                    );
                  } else {
                    await widget.dashboardController.updateTask(
                      existing.copyWith(
                        title: titleCtrl.text.trim(),
                        description: descCtrl.text.trim().isEmpty
                            ? null
                            : descCtrl.text.trim(),
                        category: category,
                        priority: priority,
                        dueAt: dueAt,
                      ),
                    );
                  }
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTaskList(List<FarmingTask> items, String emptyMsg) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyMsg, textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final FarmingTask task = items[index];
        final bool isDone = task.status == TaskStatus.completed;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Checkbox(
              value: isDone,
              onChanged: task.isArchived
                  ? null
                  : (bool? checked) async {
                      await widget.dashboardController.updateTask(
                        task.copyWith(
                          status: checked == true
                              ? TaskStatus.completed
                              : TaskStatus.pending,
                          completedAt:
                              checked == true ? DateTime.now().toUtc() : null,
                        ),
                      );
                    },
            ),
            title: Text(
              task.title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                decoration: isDone ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(
              '${task.category.replaceAll('_', ' ')} • ${task.priority.value.toUpperCase()} • '
              'Due ${_fmtDate(task.dueAt)} • ${task.isAgentSuggested ? 'AI Suggested' : 'Manual'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (String action) async {
                if (action == 'edit') {
                  await _showTaskDialog(existing: task);
                } else if (action == 'reschedule') {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: task.dueAt.toLocal(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    await widget.dashboardController.updateTask(
                      task.copyWith(
                        dueAt: picked,
                        status: TaskStatus.rescheduled,
                      ),
                    );
                  }
                } else if (action == 'archive') {
                  await widget.dashboardController.updateTask(
                    task.copyWith(isArchived: !task.isArchived),
                  );
                }
              },
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: Text('Edit'),
                ),
                const PopupMenuItem<String>(
                  value: 'reschedule',
                  child: Text('Reschedule'),
                ),
                PopupMenuItem<String>(
                  value: 'archive',
                  child: Text(task.isArchived ? 'Restore' : 'Archive'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.dashboardController,
      builder: (BuildContext context, _) {
        final List<FarmingTask> all = widget.dashboardController.state.tasks;
        final DateTime now = DateTime.now();
        final DateTime todayStart = DateTime(now.year, now.month, now.day);

        final List<FarmingTask> activeOpen = all
            .where(
              (FarmingTask t) =>
                  !t.isArchived && t.status != TaskStatus.completed,
            )
            .toList();

        final List<FarmingTask> today = activeOpen
            .where((FarmingTask t) => _isSameDay(t.dueAt.toLocal(), now))
            .toList();
        final List<FarmingTask> overdue = activeOpen
            .where((FarmingTask t) => t.dueAt.toLocal().isBefore(todayStart))
            .toList();
        final List<FarmingTask> upcoming = activeOpen
            .where(
              (FarmingTask t) =>
                  !_isSameDay(t.dueAt.toLocal(), now) &&
                  !t.dueAt.toLocal().isBefore(todayStart),
            )
            .toList();
        final List<FarmingTask> completed = all
            .where(
              (FarmingTask t) =>
                  !t.isArchived && t.status == TaskStatus.completed,
            )
            .toList();
        final List<FarmingTask> archived =
            all.where((FarmingTask t) => t.isArchived).toList();

        return DefaultTabController(
          length: 5,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Daily Farming Tasks'),
              bottom: const TabBar(
                isScrollable: true,
                tabs: <Tab>[
                  Tab(text: 'Today'),
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Overdue'),
                  Tab(text: 'Completed'),
                  Tab(text: 'Archived'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _showTaskDialog(),
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Add Task'),
            ),
            body: TabBarView(
              children: <Widget>[
                _buildTaskList(today, 'No tasks scheduled for today.'),
                _buildTaskList(upcoming, 'No upcoming tasks.'),
                _buildTaskList(overdue, 'No overdue tasks.'),
                _buildTaskList(completed, 'No completed tasks yet.'),
                _buildTaskList(archived, 'No archived tasks.'),
              ],
            ),
          ),
        );
      },
    );
  }
}
