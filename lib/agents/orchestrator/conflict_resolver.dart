import '../base/agent_interface.dart';
import '../services/farm_context_service.dart';

/// Describes a detected conflict between recommendations, data, or tasks, and
/// the deterministic safety-first resolution applied.
class ConflictResolutionNote {
  const ConflictResolutionNote({
    required this.conflictCode,
    required this.description,
    required this.resolution,
    required this.winningDomain,
  });

  final String conflictCode;
  final String description;
  final String resolution;
  final AgentDomain winningDomain;
}

/// Resolves conflicting recommendations across agents, tasks, and data quality.
class RecommendationConflictResolver {
  const RecommendationConflictResolver();

  List<ConflictResolutionNote> resolve({
    required List<AgentResult> agentResults,
    required DigitalFarmContextBundle contextBundle,
    bool weatherStaleOrMissing = false,
    bool marketDataStaleOrMissing = false,
  }) {
    final List<ConflictResolutionNote> notes = <ConflictResolutionNote>[];

    // 1. Weather postponing irrigation vs pending irrigation task
    final bool weatherAdvisesPostponeIrrigation = agentResults.any(
      (AgentResult r) =>
          r.domain == AgentDomain.weatherAndWater &&
          (r.summary.toLowerCase().contains('postpone irrigation') ||
              r.summary.toLowerCase().contains('delay irrigation') ||
              r.summary.toLowerCase().contains('rainfall')),
    );
    final bool hasPendingIrrigationTask = contextBundle.upcomingTasks.any(
      (t) => t.category == 'irrigation',
    );
    if (weatherAdvisesPostponeIrrigation && hasPendingIrrigationTask) {
      notes.add(
        const ConflictResolutionNote(
          conflictCode: 'weather_vs_irrigation_task',
          description:
              'Weather & Water Agent flagged rainfall/postponement while an irrigation task is pending.',
          resolution:
              'Prioritized water safety: recommend postponing/rescheduling irrigation pending user confirmation.',
          winningDomain: AgentDomain.weatherAndWater,
        ),
      );
    }

    // 2. Crop health / soil recommendation with incomplete soil profile
    final bool hasCropResult = agentResults.any(
      (AgentResult r) => r.domain == AgentDomain.cropIntelligence,
    );
    if (hasCropResult &&
        contextBundle.missingDataFields.contains('soil_profile')) {
      notes.add(
        const ConflictResolutionNote(
          conflictCode: 'crop_vs_missing_soil',
          description:
              'Crop intelligence evaluated without a recorded SoilProfile.',
          resolution:
              'Marked soil-dependent advice as uncertain until soil pH/NPK data is recorded.',
          winningDomain: AgentDomain.orchestrator,
        ),
      );
    }

    // 3. Market recommendation with missing or stale mandi price data
    final bool hasMarketResult = agentResults.any(
      (AgentResult r) => r.domain == AgentDomain.marketAndTrade,
    );
    if (hasMarketResult && marketDataStaleOrMissing) {
      notes.add(
        const ConflictResolutionNote(
          conflictCode: 'market_stale_or_missing',
          description:
              'Market guidance requested while mandi price cache is missing or stale.',
          resolution:
              'Withheld live price claims and flagged data staleness explicitly.',
          winningDomain: AgentDomain.marketAndTrade,
        ),
      );
    }

    if (weatherStaleOrMissing &&
        agentResults.any((AgentResult r) => r.domain == AgentDomain.weatherAndWater)) {
      notes.add(
        const ConflictResolutionNote(
          conflictCode: 'weather_stale_or_missing',
          description:
              'Weather & Water evaluation ran without fresh live weather cache.',
          resolution:
              'Marked weather dependency as unverified/offline rather than fabricating a forecast.',
          winningDomain: AgentDomain.orchestrator,
        ),
      );
    }

    return notes;
  }
}
