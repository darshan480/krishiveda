import 'package:flutter/material.dart';

import '../../../../core/sync/sync_engine.dart';
import '../../../auth/presentation/auth_controller.dart';

/// Displays local-to-cloud synchronization queue status, conflict indicators,
/// and manual sync/retry triggers.
class SyncStatusScreen extends StatefulWidget {
  const SyncStatusScreen({
    super.key,
    required this.syncEngine,
    required this.authController,
  });

  final SyncEngine syncEngine;
  final AuthController authController;

  @override
  State<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends State<SyncStatusScreen> {
  String get _ownerId =>
      widget.authController.state.session?.user.id ??
      widget.authController.state.localUser?.id ??
      '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_ownerId.isNotEmpty) {
        widget.syncEngine.refreshCounts(_ownerId);
      }
    });
  }

  Future<void> _syncNow() async {
    if (_ownerId.isEmpty) return;
    final SyncStatusSnapshot result = await widget.syncEngine.synchronizeNow(
      _ownerId,
    );
    if (!mounted) return;
    final String msg = result.lastError ??
        'Sync complete. Remaining pending: ${result.pendingCount}.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _retryFailed() async {
    if (_ownerId.isEmpty) return;
    final SyncStatusSnapshot result = await widget.syncEngine.retryFailed(
      _ownerId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.lastError ??
              'Retry finished. Failed: ${result.failedCount}, Conflicts: ${result.conflictCount}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isOnlineAuth = !widget.authController.state.isOfflineSession &&
        widget.syncEngine.remoteAdapter.isAvailable;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Sync Status')),
      body: ListenableBuilder(
        listenable: widget.syncEngine,
        builder: (BuildContext context, Widget? child) {
          final SyncStatusSnapshot snap = widget.syncEngine.snapshot;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: ListTile(
                  leading: Icon(
                    isOnlineAuth ? Icons.cloud_done_outlined : Icons.cloud_off,
                    color: isOnlineAuth
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  title: Text(
                    isOnlineAuth
                        ? 'Supabase Cloud Session Connected'
                        : 'Offline / Local-First Mode',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    isOnlineAuth
                        ? 'Authenticated changes can synchronize to Supabase PostgreSQL.'
                        : 'Changes are safely queued in SQLite and will sync when signed in online.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _CountCard(
                      label: 'Pending',
                      count: snap.pendingCount,
                      icon: Icons.hourglass_top_outlined,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CountCard(
                      label: 'Failed',
                      count: snap.failedCount,
                      icon: Icons.error_outline,
                      color: colorScheme.error,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CountCard(
                      label: 'Conflicts',
                      count: snap.conflictCount,
                      icon: Icons.warning_amber_outlined,
                      color: colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (snap.lastSyncedAtUtc != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.schedule),
                    title: const Text('Last Synced (UTC)'),
                    subtitle: Text(snap.lastSyncedAtUtc!.toIso8601String()),
                  ),
                ),
              if (snap.lastError != null && snap.lastError!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Card(
                  color: colorScheme.errorContainer,
                  child: ListTile(
                    leading: Icon(
                      Icons.info_outline,
                      color: colorScheme.onErrorContainer,
                    ),
                    title: Text(
                      'Sync Notice',
                      style: TextStyle(
                        color: colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      snap.lastError!,
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: snap.isSyncing ? null : _syncNow,
                icon: snap.isSyncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: Text(snap.isSyncing ? 'Synchronizing...' : 'Synchronize Now'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed:
                    snap.isSyncing || snap.failedCount == 0 ? null : _retryFailed,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry Failed Items'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: <Widget>[
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
            ),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
