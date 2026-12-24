import '../base/agent_interface.dart';

/// Structured agricultural intents supported by the deterministic offline
/// router and future optional LLM classifiers.
enum AgriculturalIntent {
  cropRecommendation('crop_recommendation'),
  cropDiseaseAssistance('crop_disease_assistance'),
  cropRotation('crop_rotation'),
  irrigationPlanning('irrigation_planning'),
  weatherRisk('weather_risk'),
  harvestPlanning('harvest_planning'),
  mandiPriceInformation('mandi_price_information'),
  buyerMatching('buyer_matching'),
  loanAffordability('loan_affordability'),
  governmentSchemeAssistance('government_scheme_assistance'),
  wasteUtilization('waste_utilization'),
  equipmentAssistance('equipment_assistance'),
  dailyFarmingTasks('daily_farming_tasks'),
  unknown('unknown');

  const AgriculturalIntent(this.id);
  final String id;
}

/// Output of intent classification containing primary/secondary intents,
/// matched keywords, and explicit routing metadata.
class IntentMatchResult {
  const IntentMatchResult({
    required this.primaryIntent,
    this.secondaryIntents = const <AgriculturalIntent>[],
    this.matchedKeywords = const <String>[],
    this.confidence = 0.0,
    this.isDeterministic = true,
  });

  final AgriculturalIntent primaryIntent;
  final List<AgriculturalIntent> secondaryIntents;
  final List<String> matchedKeywords;
  final double confidence;

  /// Explicitly indicates deterministic keyword routing rather than an LLM.
  final bool isDeterministic;

  bool get isUnknown => primaryIntent == AgriculturalIntent.unknown;

  List<AgriculturalIntent> get allIntents => <AgriculturalIntent>[
        if (!isUnknown) primaryIntent,
        ...secondaryIntents,
      ];
}

/// Optional interface for future LLM-based intent classification.
abstract interface class IntentClassifier {
  Future<IntentMatchResult> classify(String input);
}

/// Deterministic offline keyword/phrase router for agricultural requests.
///
/// Does not claim to be an LLM and returns [AgriculturalIntent.unknown] when
/// no supported agricultural keywords match reliably.
class DeterministicIntentRouter implements IntentClassifier {
  const DeterministicIntentRouter();

  static const Map<AgriculturalIntent, List<String>> _keywordRules =
      <AgriculturalIntent, List<String>>{
    AgriculturalIntent.dailyFarmingTasks: <String>[
      'task',
      'tasks',
      'inspect',
      'inspection',
      'schedule',
      'reschedule',
      'reminder',
      'todo',
      'work',
      'chore',
      'कार्य',
      'टास्क',
      'निरीक्षण',
      'काम',
      'कामे',
    ],
    AgriculturalIntent.cropDiseaseAssistance: <String>[
      'disease',
      'pest',
      'blight',
      'spot',
      'yellowing',
      'wilt',
      'fungus',
      'insect',
      'symptom',
      'leaf',
      'रोग',
      'कीड',
      'बीमारी',
      'पत्ती',
      'पान',
    ],
    AgriculturalIntent.cropRotation: <String>[
      'rotation',
      'rotate',
      'next crop',
      'previous crop',
      'फसल चक्र',
      'पीक फेरबदल',
    ],
    AgriculturalIntent.cropRecommendation: <String>[
      'recommend crop',
      'which crop',
      'what crop',
      'suitable crop',
      'sow',
      'planting',
      'crop suit',
      'फसल',
      'पीक',
      'बुवाई',
      'पेरणी',
    ],
    AgriculturalIntent.irrigationPlanning: <String>[
      'irrigate',
      'irrigation',
      'water',
      'drip',
      'sprinkler',
      'moisture',
      'सिंचाई',
      'पानी',
      'सिंचन',
      'पाणी',
    ],
    AgriculturalIntent.weatherRisk: <String>[
      'weather',
      'rain',
      'rainfall',
      'storm',
      'heatwave',
      'frost',
      'forecast',
      'drought',
      'मौसम',
      'बारिश',
      'हवामान',
      'पाऊस',
    ],
    AgriculturalIntent.harvestPlanning: <String>[
      'harvest',
      'harvesting',
      'yield',
      'maturity',
      'reap',
      'कटाई',
      'कापणी',
      'उपज',
    ],
    AgriculturalIntent.mandiPriceInformation: <String>[
      'mandi',
      'price',
      'market rate',
      'rate',
      'quintal',
      'मंडी',
      'भाव',
      'बाजार भाव',
    ],
    AgriculturalIntent.buyerMatching: <String>[
      'buyer',
      'sell',
      'selling',
      'market',
      'produce',
      'खरीदार',
      'बेचना',
      'विक्री',
    ],
    AgriculturalIntent.loanAffordability: <String>[
      'loan',
      'emi',
      'credit',
      'interest',
      'afford',
      'finance',
      'expense',
      'ऋण',
      'कर्ज',
      'खर्च',
    ],
    AgriculturalIntent.governmentSchemeAssistance: <String>[
      'scheme',
      'subsidy',
      'government',
      'pm-kisan',
      'insurance',
      'fasal bima',
      'योजना',
      'बीमा',
      'विमा',
    ],
    AgriculturalIntent.wasteUtilization: <String>[
      'waste',
      'compost',
      'biomass',
      'biogas',
      'residue',
      'recycle',
      'spoil',
      'कचरा',
      'खाद',
      'बायोगैस',
    ],
    AgriculturalIntent.equipmentAssistance: <String>[
      'equipment',
      'tractor',
      'harvester',
      'sprayer',
      'machinery',
      'rent',
      'ट्रैक्टर',
      'मशीन',
      'यंत्र',
    ],
  };

  @override
  Future<IntentMatchResult> classify(String input) async {
    return classifySync(input);
  }

  IntentMatchResult classifySync(String input) {
    final String normalized = input.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const IntentMatchResult(primaryIntent: AgriculturalIntent.unknown);
    }

    final List<(AgriculturalIntent, int, List<String>)> scored =
        <(AgriculturalIntent, int, List<String>)>[];

    for (final MapEntry<AgriculturalIntent, List<String>> entry
        in _keywordRules.entries) {
      final List<String> hits = <String>[];
      for (final String kw in entry.value) {
        if (normalized.contains(kw)) {
          hits.add(kw);
        }
      }
      if (hits.isNotEmpty) {
        scored.add((entry.key, hits.length, hits));
      }
    }

    if (scored.isEmpty) {
      return const IntentMatchResult(primaryIntent: AgriculturalIntent.unknown);
    }

    scored.sort(
      (
        (AgriculturalIntent, int, List<String>) a,
        (AgriculturalIntent, int, List<String>) b,
      ) =>
          b.$2.compareTo(a.$2),
    );

    final AgriculturalIntent primary = scored.first.$1;
    final List<AgriculturalIntent> secondary = scored
        .skip(1)
        .map(((AgriculturalIntent, int, List<String>) e) => e.$1)
        .toList();
    final List<String> allHits = scored
        .expand(((AgriculturalIntent, int, List<String>) e) => e.$3)
        .toSet()
        .toList();

    return IntentMatchResult(
      primaryIntent: primary,
      secondaryIntents: secondary,
      matchedKeywords: allHits,
      confidence: (0.6 + (scored.first.$2 * 0.1)).clamp(0.0, 0.95),
      isDeterministic: true,
    );
  }

  /// Maps an [AgriculturalIntent] to collaborating [AgentDomain]s.
  static List<AgentDomain> domainsForIntent(AgriculturalIntent intent) {
    switch (intent) {
      case AgriculturalIntent.cropRecommendation:
      case AgriculturalIntent.cropDiseaseAssistance:
      case AgriculturalIntent.cropRotation:
        return const <AgentDomain>[AgentDomain.cropIntelligence];
      case AgriculturalIntent.harvestPlanning:
      case AgriculturalIntent.wasteUtilization:
        return const <AgentDomain>[
          AgentDomain.cropIntelligence,
          AgentDomain.resourceAndSustainability,
          AgentDomain.marketAndTrade,
          AgentDomain.financeAndRisk,
        ];
      case AgriculturalIntent.irrigationPlanning:
      case AgriculturalIntent.weatherRisk:
        return const <AgentDomain>[
          AgentDomain.weatherAndWater,
          AgentDomain.cropIntelligence,
          AgentDomain.farmOperations,
        ];
      case AgriculturalIntent.mandiPriceInformation:
      case AgriculturalIntent.buyerMatching:
        return const <AgentDomain>[AgentDomain.marketAndTrade];
      case AgriculturalIntent.loanAffordability:
      case AgriculturalIntent.governmentSchemeAssistance:
        return const <AgentDomain>[AgentDomain.financeAndRisk];
      case AgriculturalIntent.equipmentAssistance:
        return const <AgentDomain>[AgentDomain.resourceAndSustainability];
      case AgriculturalIntent.dailyFarmingTasks:
        return const <AgentDomain>[
          AgentDomain.cropIntelligence,
          AgentDomain.weatherAndWater,
          AgentDomain.farmOperations,
        ];
      case AgriculturalIntent.unknown:
        return const <AgentDomain>[];
    }
  }
}
