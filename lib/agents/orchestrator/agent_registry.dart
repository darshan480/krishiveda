import '../base/agent_interface.dart';

/// Metadata & capability descriptor for each specialized agent in KRISHIVEDA.
class AgentDescriptor {
  const AgentDescriptor({
    required this.id,
    required this.domain,
    required this.name,
    required this.supportedCapabilities,
    required this.requiredContext,
    required this.requiredTools,
    required this.supportsOffline,
    this.isImplemented = false,
    this.implementation,
  });

  final String id;
  final AgentDomain domain;
  final String name;
  final List<String> supportedCapabilities;
  final List<String> requiredContext;
  final List<String> requiredTools;
  final bool supportsOffline;
  final bool isImplemented;
  final KrishivedaAgent? implementation;

  bool get isAvailable => isImplemented && implementation != null;
}

/// Central registry for the 6 specialized KRISHIVEDA agents.
///
/// Pre-registers all 6 domains so capability lookup and unavailable-agent
/// reporting work deterministically without faking unimplemented Phase 7 agents.
class AgentRegistry {
  AgentRegistry({Map<AgentDomain, AgentDescriptor>? initial}) {
    if (initial != null) {
      _descriptors.addAll(initial);
    } else {
      _registerDefaults();
    }
  }

  final Map<AgentDomain, AgentDescriptor> _descriptors =
      <AgentDomain, AgentDescriptor>{};

  void _registerDefaults() {
    for (final AgentDescriptor d in defaultCatalog) {
      _descriptors[d.domain] = d;
    }
  }

  static const List<AgentDescriptor> defaultCatalog = <AgentDescriptor>[
    AgentDescriptor(
      id: 'crop_intelligence',
      domain: AgentDomain.cropIntelligence,
      name: 'Crop Intelligence Agent',
      supportedCapabilities: <String>[
        'crop_recommendation',
        'crop_rotation',
        'crop_disease_assistance',
        'harvest_planning',
      ],
      requiredContext: <String>['farmContext', 'cropContext'],
      requiredTools: <String>['read_farm_info', 'read_crop_records'],
      supportsOffline: true,
    ),
    AgentDescriptor(
      id: 'weather_water',
      domain: AgentDomain.weatherAndWater,
      name: 'Weather & Water Agent',
      supportedCapabilities: <String>[
        'weather_risk',
        'irrigation_planning',
      ],
      requiredContext: <String>['farmContext', 'weatherContext'],
      requiredTools: <String>['read_farm_info', 'read_cached_weather'],
      supportsOffline: true,
    ),
    AgentDescriptor(
      id: 'market_trade',
      domain: AgentDomain.marketAndTrade,
      name: 'Market & Trade Agent',
      supportedCapabilities: <String>[
        'mandi_price_information',
        'buyer_matching',
      ],
      requiredContext: <String>['cropContext'],
      requiredTools: <String>['read_crop_records'],
      supportsOffline: false,
    ),
    AgentDescriptor(
      id: 'finance_risk',
      domain: AgentDomain.financeAndRisk,
      name: 'Finance & Risk Agent',
      supportedCapabilities: <String>[
        'loan_affordability',
        'government_scheme_assistance',
      ],
      requiredContext: <String>['financialContext', 'farmContext'],
      requiredTools: <String>['read_financial_summary'],
      supportsOffline: true,
    ),
    AgentDescriptor(
      id: 'resource_sustainability',
      domain: AgentDomain.resourceAndSustainability,
      name: 'Resource & Sustainability Agent',
      supportedCapabilities: <String>[
        'waste_utilization',
        'equipment_assistance',
      ],
      requiredContext: <String>['resourceContext', 'farmContext'],
      requiredTools: <String>['read_farm_info', 'read_crop_records'],
      supportsOffline: true,
    ),
    AgentDescriptor(
      id: 'farm_operations',
      domain: AgentDomain.farmOperations,
      name: 'Farm Operations Agent',
      supportedCapabilities: <String>[
        'daily_farming_tasks',
        'task_scheduling',
        'inspection_planning',
      ],
      requiredContext: <String>['farmContext', 'cropContext'],
      requiredTools: <String>[
        'read_farming_tasks',
        'create_farming_task',
        'update_farming_task',
      ],
      supportsOffline: true,
    ),
  ];

  void register(AgentDescriptor descriptor) {
    _descriptors[descriptor.domain] = descriptor;
  }

  AgentDescriptor? getByDomain(AgentDomain domain) => _descriptors[domain];

  AgentDescriptor? getById(String id) {
    for (final AgentDescriptor d in _descriptors.values) {
      if (d.id == id) return d;
    }
    return null;
  }

  List<AgentDescriptor> listAll() => _descriptors.values.toList();

  List<AgentDescriptor> findByCapability(String capability) {
    return _descriptors.values
        .where(
          (AgentDescriptor d) => d.supportedCapabilities.contains(capability),
        )
        .toList();
  }
}
