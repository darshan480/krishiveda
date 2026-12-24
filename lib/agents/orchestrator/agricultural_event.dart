import '../../core/utils/uuid_generator.dart';
import '../base/agent_interface.dart';

/// Structured agricultural event types processed by the Master AI Orchestrator.
///
/// Note: Events are dispatched explicitly by user/app actions; continuous
/// background monitoring requires Android WorkManager scheduling in later phases.
enum AgriculturalEventType {
  newCropAdded('new_crop_added'),
  cropGrowthRecorded('crop_growth_recorded'),
  diseaseSymptomsRecorded('disease_symptoms_recorded'),
  upcomingFarmingTask('upcoming_farming_task'),
  overdueFarmingTask('overdue_farming_task'),
  weatherUpdate('weather_update'),
  rainfallRisk('rainfall_risk'),
  harvestApproaching('harvest_approaching'),
  agriculturalWasteRecorded('agricultural_waste_recorded'),
  loanRepaymentApproaching('loan_repayment_approaching'),
  marketPriceOpportunity('market_price_opportunity'),
  schemeDeadlineApproaching('scheme_deadline_approaching');

  const AgriculturalEventType(this.id);
  final String id;
}

/// Event envelope with deterministic deduplication key.
class AgriculturalEvent {
  AgriculturalEvent({
    String? id,
    required this.type,
    required this.ownerId,
    this.farmId,
    this.cropRecordId,
    this.dedupKey,
    this.payload = const <String, Object?>{},
    DateTime? occurredAt,
  })  : id = id ?? UuidGenerator.v4(),
        occurredAt = (occurredAt ?? DateTime.now()).toUtc();

  final String id;
  final AgriculturalEventType type;
  final String ownerId;
  final String? farmId;
  final String? cropRecordId;
  final String? dedupKey;
  final Map<String, Object?> payload;
  final DateTime occurredAt;

  String get effectiveDedupKey =>
      dedupKey ?? '${ownerId}_${type.id}_${farmId ?? ''}_${cropRecordId ?? ''}';
}

/// Routes structured agricultural events and deduplicates repeated triggers.
class AgriculturalEventProcessor {
  final Set<String> _processedDedupKeys = <String>{};

  bool isDuplicate(AgriculturalEvent event) =>
      _processedDedupKeys.contains(event.effectiveDedupKey);

  bool markProcessedIfNew(AgriculturalEvent event) {
    final String key = event.effectiveDedupKey;
    if (_processedDedupKeys.contains(key)) {
      return false;
    }
    _processedDedupKeys.add(key);
    return true;
  }

  void clearDedupHistory() => _processedDedupKeys.clear();

  /// Maps event types to relevant specialized agent domains.
  List<AgentDomain> targetDomainsForEvent(AgriculturalEventType type) {
    switch (type) {
      case AgriculturalEventType.newCropAdded:
      case AgriculturalEventType.cropGrowthRecorded:
      case AgriculturalEventType.diseaseSymptomsRecorded:
      case AgriculturalEventType.harvestApproaching:
        return const <AgentDomain>[
          AgentDomain.cropIntelligence,
          AgentDomain.farmOperations,
        ];
      case AgriculturalEventType.upcomingFarmingTask:
      case AgriculturalEventType.overdueFarmingTask:
        return const <AgentDomain>[AgentDomain.farmOperations];
      case AgriculturalEventType.weatherUpdate:
        return const <AgentDomain>[AgentDomain.weatherAndWater];
      case AgriculturalEventType.rainfallRisk:
        return const <AgentDomain>[
          AgentDomain.weatherAndWater,
          AgentDomain.cropIntelligence,
          AgentDomain.farmOperations,
        ];
      case AgriculturalEventType.agriculturalWasteRecorded:
        return const <AgentDomain>[
          AgentDomain.resourceAndSustainability,
          AgentDomain.marketAndTrade,
        ];
      case AgriculturalEventType.loanRepaymentApproaching:
      case AgriculturalEventType.schemeDeadlineApproaching:
        return const <AgentDomain>[AgentDomain.financeAndRisk];
      case AgriculturalEventType.marketPriceOpportunity:
        return const <AgentDomain>[AgentDomain.marketAndTrade];
    }
  }
}
