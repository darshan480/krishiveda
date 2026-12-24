import 'package:flutter/material.dart';

import '../../../../core/services/proactive_monitor_service.dart';
import '../../../../data/models/supporting_models.dart';
import '../../../../data/repositories/sqlite_notification_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Smart Notification Center displaying proactive local farm, weather, and
/// harvest alerts persisted in SQLite (`notification_records`).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.notificationRepository,
    required this.dashboardController,
    this.proactiveMonitorService,
  });

  final SqliteNotificationRepository notificationRepository;
  final DashboardController dashboardController;
  final ProactiveMonitorService? proactiveMonitorService;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationRecord> _notifications = <NotificationRecord>[];
  bool _loading = true;
  String? _error;

  String get _ownerId =>
      widget.dashboardController.authController.state.session?.user.id ??
      widget.dashboardController.authController.state.localUser?.id ??
      '';

  @override
  void initState() {
    super.initState();
    _refreshAndEvaluate();
  }

  Future<void> _refreshAndEvaluate() async {
    if (_ownerId.isEmpty) {
      setState(() {
        _loading = false;
        _notifications = <NotificationRecord>[];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (widget.proactiveMonitorService != null) {
        final state = widget.dashboardController.state;
        await widget.proactiveMonitorService!.evaluateAndNotify(
          ownerId: _ownerId,
          tasks: state.tasks,
          crops: state.crops,
        );
      }
      final List<NotificationRecord> unread =
          await widget.notificationRepository.listUnreadForUser(_ownerId);
      if (!mounted) return;
      setState(() {
        _notifications = unread;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markRead(NotificationRecord record) async {
    if (_ownerId.isEmpty) return;
    await widget.notificationRepository.markAsRead(
      record.id,
      ownerId: _ownerId,
    );
    await _refreshAndEvaluate();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Notification Center'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Evaluate & Refresh',
            onPressed: _refreshAndEvaluate,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : _notifications.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.notifications_none,
                              size: 52,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No unread agricultural alerts',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Overdue tasks, approaching harvests (within 7 days), and heavy rainfall alerts appear here automatically.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _refreshAndEvaluate,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (BuildContext context, int index) {
                          final NotificationRecord item = _notifications[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primaryContainer,
                                child: Icon(
                                  _iconForCategory(item.category),
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              title: Text(
                                item.title,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const SizedBox(height: 4),
                                  Text(item.body),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    children: <Widget>[
                                      Chip(
                                        label: Text(item.category),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      if (item.isVoiceAlert)
                                        const Chip(
                                          label: Text('Voice Eligible'),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                tooltip: 'Mark as read',
                                onPressed: () => _markRead(item),
                                icon: const Icon(Icons.check_circle_outline),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'weather_alert':
        return Icons.thunderstorm_outlined;
      case 'harvest_alert':
        return Icons.agriculture_outlined;
      case 'task_alert':
        return Icons.task_alt_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }
}
