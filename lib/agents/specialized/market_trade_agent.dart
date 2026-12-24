import '../../data/models/marketplace_models.dart';
import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../services/farm_context_service.dart';
import 'specialized_agent_base.dart';

/// Transparent buyer requirement descriptor for matching without fake buyers.
class BuyerMatchCandidate {
  const BuyerMatchCandidate({
    required this.buyerName,
    required this.commodityName,
    required this.requiredQuantityKg,
    this.maxPricePerKgPaise,
    this.locationName,
  });

  final String buyerName;
  final String commodityName;
  final double requiredQuantityKg;
  final int? maxPricePerKgPaise;
  final String? locationName;
}

/// Optional integration interface for Gauri's marketplace, mandi & cold storage.
abstract interface class MarketIntelligenceGateway {
  Future<List<BuyerMatchCandidate>> findBuyers({
    required String commodityName,
    String? locationName,
  });
}

/// Agent 3: Market & Trade Agent (transparent matching + honest unavailable states).
class MarketTradeAgent extends SpecializedKrishivedaAgent {
  MarketTradeAgent({this.marketGateway, this.marketplaceRepository});

  final MarketIntelligenceGateway? marketGateway;
  final SqliteMarketplaceRepository? marketplaceRepository;

  @override
  String get agentId => 'market_trade';
  @override
  String get agentName => 'Market & Trade Agent';
  @override
  AgentDomain get domain => AgentDomain.marketAndTrade;
  @override
  bool get supportsOfflineExecution => false;

  @override
  List<String> get supportedIntents => const <String>[
        'mandi_price_information',
        'buyer_matching',
      ];

  @override
  List<String> get supportedCapabilities => supportedIntents;

  @override
  List<String> get requiredContext => const <String>['cropContext', 'farmContext'];

  @override
  List<String> get availableTools => const <String>['read_crop_records'];

  /// Transparent deterministic buyer matching using commodity, quantity, and location.
  List<BuyerMatchCandidate> matchBuyers({
    required List<BuyerMatchCandidate> candidates,
    required String commodityName,
    required double availableKg,
    String? farmerLocation,
  }) {
    final String target = commodityName.trim().toLowerCase();
    final List<BuyerMatchCandidate> matched = candidates.where(
      (BuyerMatchCandidate b) {
        final bool commodityOk = b.commodityName.trim().toLowerCase() == target;
        final bool qtyOk = availableKg <= 0 || b.requiredQuantityKg <= availableKg * 2;
        return commodityOk && qtyOk;
      },
    ).toList();

    if (farmerLocation != null && farmerLocation.trim().isNotEmpty) {
      final String loc = farmerLocation.trim().toLowerCase();
      matched.sort((BuyerMatchCandidate a, BuyerMatchCandidate b) {
        final int aScore =
            (a.locationName?.toLowerCase().contains(loc) ?? false) ? 0 : 1;
        final int bScore =
            (b.locationName?.toLowerCase().contains(loc) ?? false) ? 0 : 1;
        return aScore.compareTo(bScore);
      });
    }
    return matched;
  }

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final DigitalFarmContextBundle? bundle =
        context.metadata['contextBundle'] as DigitalFarmContextBundle?;
    final CropContext? crop = context.cropContext;
    final FarmContext? farm = context.farmContext;

    final List<String> missing = <String>[
      if (crop == null) 'active_crop',
    ];
    final List<String> evidence = <String>[];
    final double harvestedMarketableKg = bundle == null
        ? 0
        : bundle.harvestHistory.fold<double>(
            0,
            (double sum, h) => sum + (h.marketableQuantity ?? 0),
          );
    if (harvestedMarketableKg > 0) {
      evidence.add(
        'Marketable produce recorded: ${harvestedMarketableKg.toStringAsFixed(1)} kg',
      );
    }

    final List<BuyerMatchCandidate>? injectedBuyers =
        context.metadata['buyerCandidates'] as List<BuyerMatchCandidate>?;
    List<BuyerMatchCandidate>? storedBuyers;
    if (injectedBuyers == null && marketplaceRepository != null) {
      final List<BuyerRequirement> openReqs =
          await marketplaceRepository!.listOpenBuyerRequirements(
        ownerId: bundle?.agentContext.farmId != null
            ? (context.metadata['ownerId'] as String?)
            : null,
      );
      storedBuyers = openReqs
          .map(
            (BuyerRequirement r) => BuyerMatchCandidate(
              buyerName: 'Buyer Req (${r.commodityName})',
              commodityName: r.commodityName,
              requiredQuantityKg: r.quantityKg,
              maxPricePerKgPaise: r.maxPricePerKgPaise,
              locationName: r.locationName,
            ),
          )
          .toList();
    }
    final List<BuyerMatchCandidate>? activeCandidates =
        injectedBuyers ?? storedBuyers;

    if (activeCandidates != null && crop != null) {
      final List<BuyerMatchCandidate> matches = matchBuyers(
        candidates: activeCandidates,
        commodityName: crop.cropName,
        availableKg: harvestedMarketableKg,
        farmerLocation: farm?.locationName,
      );
      return SpecializedAgentReport(
        agentId: agentId,
        agentName: agentName,
        domain: domain,
        supportedIntents: supportedIntents,
        supportedCapabilities: supportedCapabilities,
        requiredContext: requiredContext,
        availableTools: availableTools,
        supportsOffline: supportsOfflineExecution,
        summary: matches.isEmpty
            ? 'No matching buyers found for ${crop.cropName}.'
            : 'Matched ${matches.length} buyer(s) for ${crop.cropName}: ${matches.map((b) => '${b.buyerName} (${b.requiredQuantityKg.toStringAsFixed(0)} kg)').join(', ')}.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'Provided buyer records',
        riskIndicators: const <String>[],
        proposedActions: matches.isEmpty
            ? const <String>[]
            : const <String>[
                'Review buyer terms before approving any listing or sale request.',
              ],
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
        disclaimer:
            'Never publishes listings or sends purchase requests without explicit user approval.',
      ).toAgentResult();
    }

    missing.addAll(const <String>[
      'mandi_price_cache',
      'marketplace_buyer_repository',
      'cold_storage_repository',
    ]);

    return SpecializedAgentReport(
      agentId: agentId,
      agentName: agentName,
      domain: domain,
      supportedIntents: supportedIntents,
      supportedCapabilities: supportedCapabilities,
      requiredContext: requiredContext,
      availableTools: availableTools,
      supportsOffline: supportsOfflineExecution,
      summary:
          'Live mandi prices, buyer-seller directory, and cold storage finder await Gauri\'s Marketplace & Market Feed modules. '
          '${crop != null ? 'Prepared local context for ${crop.cropName} (${harvestedMarketableKg.toStringAsFixed(1)} kg marketable recorded). ' : ''}'
          'No live prices or buyers are fabricated when offline or unconnected.',
      evidenceSummary: evidence,
      missingInformation: missing,
      dataFreshness: 'Market feed & marketplace repositories unavailable',
      riskIndicators: const <String>[],
      proposedActions: const <String>[],
      requiresUserApproval: false,
      isOfflineGenerated: context.isOffline,
    ).toAgentResult();
  }
}
