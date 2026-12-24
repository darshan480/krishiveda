/// Scoped multi-turn conversation memory per authenticated user (`ownerId`),
/// preventing cross-user context leakage while resolving follow-up references.
class ConversationSessionMemory {
  ConversationSessionMemory({this.maxTurns = 10});

  final int maxTurns;
  final Map<String, List<Map<String, String>>> _turnsByOwner =
      <String, List<Map<String, String>>>{};
  final Map<String, List<String>> _lastCropsByOwner =
      <String, List<String>>{};
  final Map<String, List<String>> _factsByOwner =
      <String, List<String>>{};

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

  void saveFarmerFact(String ownerId, String fact) {
    final String clean = fact.trim();
    if (clean.isEmpty) return;
    final List<String> list =
        _factsByOwner.putIfAbsent(ownerId, () => <String>[]);
    if (!list.contains(clean)) {
      list.add(clean);
      if (list.length > 10) list.removeAt(0);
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
  }
}
