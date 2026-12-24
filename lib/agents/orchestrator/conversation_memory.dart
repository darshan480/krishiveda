import '../../data/models/agent_model.dart';
import '../../data/repositories/repository_contracts.dart';

/// Scoped multi-turn, farmer, and mission memory per authenticated user
/// (`ownerId`), preventing cross-user context leakage and supporting SQLite
/// persistence across sessions via [AgentActivityRepository].
class ConversationSessionMemory {
  ConversationSessionMemory({this.maxTurns = 10});

  final int maxTurns;
  final Map<String, List<Map<String, String>>> _turnsByOwner =
      <String, List<Map<String, String>>>{};
  final Map<String, List<String>> _lastCropsByOwner =
      <String, List<String>>{};
  final Map<String, List<String>> _factsByOwner =
      <String, List<String>>{};
  final Set<String> _hydratedOwners = <String>{};

  List<Map<String, String>> historyFor(String ownerId) =>
      List<Map<String, String>>.unmodifiable(
        _turnsByOwner[ownerId] ?? const <Map<String, String>>[],
      );

  List<String> lastCropsFor(String ownerId) =>
      List<String>.unmodifiable(
        _lastCropsByOwner[ownerId] ?? const <String>[],
      );

  List<String> factsFor(String ownerId) =>
      List<String>.unmodifiable(
        _factsByOwner[ownerId] ?? const <String>[],
      );

  /// Hydrates farmer & mission memory from SQLite `agent_activities` once per owner.
  Future<void> hydrateFromRepository(
    String ownerId,
    AgentActivityRepository repository,
  ) async {
    if (_hydratedOwners.contains(ownerId) || ownerId.trim().isEmpty) return;
    _hydratedOwners.add(ownerId);
    try {
      final List<AgentActivity> recent = await repository.listByOwner(ownerId);
      for (final AgentActivity act in recent.take(15).toList().reversed) {
        final String summary = act.decisionSummary;
        if (summary.trim().isNotEmpty) {
          saveFarmerFact(ownerId, summary);
        }
      }
    } catch (_) {
      // Keep in-memory state safely if DB is unavailable.
    }
  }

  void saveFarmerFact(String ownerId, String fact) {
    final String clean = fact.trim();
    if (clean.isEmpty) return;
    final List<String> list =
        _factsByOwner.putIfAbsent(ownerId, () => <String>[]);
    if (!list.contains(clean)) {
      list.add(clean);
      if (list.length > 12) list.removeAt(0);
    }
  }

  void recordTurn({
    required String ownerId,
    required String role,
    required String content,
  }) {
    final List<Map<String, String>> list =
        _turnsByOwner.putIfAbsent(ownerId, () => <Map<String, String>>[]);
    list.add(<String, String>{'role': role, 'content': content});
    if (list.length > maxTurns) {
      list.removeAt(0);
    }
  }

  void rememberCrops(String ownerId, List<String> cropNames) {
    _lastCropsByOwner[ownerId] = List<String>.from(cropNames);
  }

  void clearOwner(String ownerId) {
    _turnsByOwner.remove(ownerId);
    _lastCropsByOwner.remove(ownerId);
    _factsByOwner.remove(ownerId);
    _hydratedOwners.remove(ownerId);
  }
}
