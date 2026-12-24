import 'package:flutter/material.dart';

/// Primary bottom navigation destinations (strictly 5 tabs, no AI tab).
enum PrimaryNavDestination {
  home('Home', Icons.home_outlined, Icons.home_rounded),
  myFarm('My Farm', Icons.landscape_outlined, Icons.landscape_rounded),
  community('Community', Icons.groups_outlined, Icons.groups_rounded),
  marketplace('Market', Icons.storefront_outlined, Icons.storefront_rounded),
  more('More', Icons.menu_rounded, Icons.menu_rounded);

  const PrimaryNavDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Centralized feature entry ensuring each dedicated feature has strictly one
/// primary navigation location (preventing duplicate primary feature cards).
class AppFeatureEntry {
  const AppFeatureEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.destination,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final PrimaryNavDestination destination;
}

/// Single source of truth for KRISHIVEDA's approved feature distribution.
abstract final class AppFeatureRegistry {
  /// Strictly 6 approved Farmer Home ("Farm Essentials") cards in exact
  /// 2-column x 3-row order:
  ///   [Agri Equipment]    [Crop Disease]
  ///   [My Crop]           [Waste to Value]
  ///   [Smart Irrigation]  [Government Schemes]
  static const List<AppFeatureEntry> homeEssentials = <AppFeatureEntry>[
    AppFeatureEntry(
      id: 'agri_equipment',
      title: 'Agri Equipment',
      subtitle: 'Rent farm equipment.',
      icon: Icons.agriculture_outlined,
      destination: PrimaryNavDestination.home,
    ),
    AppFeatureEntry(
      id: 'crop_disease',
      title: 'Crop Disease',
      subtitle: 'Detect crop diseases.',
      icon: Icons.biotech_outlined,
      destination: PrimaryNavDestination.home,
    ),
    AppFeatureEntry(
      id: 'my_crop',
      title: 'My Crop',
      subtitle: 'Manage your crops.',
      icon: Icons.grass_outlined,
      destination: PrimaryNavDestination.home,
    ),
    AppFeatureEntry(
      id: 'waste_to_value',
      title: 'Waste to Value',
      subtitle: 'Turn waste into value.',
      icon: Icons.recycling_outlined,
      destination: PrimaryNavDestination.home,
    ),
    AppFeatureEntry(
      id: 'smart_irrigation',
      title: 'Smart Irrigation',
      subtitle: 'Manage farm water.',
      icon: Icons.water_drop_outlined,
      destination: PrimaryNavDestination.home,
    ),
    AppFeatureEntry(
      id: 'government_schemes',
      title: 'Government Schemes',
      subtitle: 'Explore benefits.',
      icon: Icons.policy_outlined,
      destination: PrimaryNavDestination.home,
    ),
  ];

  static const List<AppFeatureEntry> myFarmFeatures = <AppFeatureEntry>[
    AppFeatureEntry(
      id: 'digital_farm_profile',
      title: 'Digital Farm Profile',
      subtitle: 'Farms, plots, and boundaries.',
      icon: Icons.landscape_outlined,
      destination: PrimaryNavDestination.myFarm,
    ),
    AppFeatureEntry(
      id: 'soil_water_profile',
      title: 'Soil & Water Profile',
      subtitle: 'pH, NPK, and water sources.',
      icon: Icons.terrain_outlined,
      destination: PrimaryNavDestination.myFarm,
    ),
    AppFeatureEntry(
      id: 'daily_farming_tasks',
      title: 'Daily Farming Tasks',
      subtitle: 'Schedules and reminders.',
      icon: Icons.task_alt_outlined,
      destination: PrimaryNavDestination.myFarm,
    ),
    AppFeatureEntry(
      id: 'farm_worker_management',
      title: 'Farm Worker Management',
      subtitle: 'Assignments and attendance.',
      icon: Icons.engineering_outlined,
      destination: PrimaryNavDestination.myFarm,
    ),
  ];

  static const List<AppFeatureEntry> communityFeatures = <AppFeatureEntry>[
    AppFeatureEntry(
      id: 'community_feed',
      title: 'Community Feed',
      subtitle: 'Regional farmer discussions.',
      icon: Icons.forum_outlined,
      destination: PrimaryNavDestination.community,
    ),
    AppFeatureEntry(
      id: 'expert_assistance',
      title: 'Expert Assistance',
      subtitle: 'Verified agronomy Q&A.',
      icon: Icons.verified_user_outlined,
      destination: PrimaryNavDestination.community,
    ),
  ];

  static const List<AppFeatureEntry> marketplaceFeatures = <AppFeatureEntry>[
    AppFeatureEntry(
      id: 'produce_marketplace',
      title: 'Agricultural Produce',
      subtitle: 'List harvests and find buyers.',
      icon: Icons.shopping_basket_outlined,
      destination: PrimaryNavDestination.marketplace,
    ),
    AppFeatureEntry(
      id: 'buyer_requirements',
      title: 'Buyer Requirements',
      subtitle: 'Browse active demand.',
      icon: Icons.assignment_outlined,
      destination: PrimaryNavDestination.marketplace,
    ),
    AppFeatureEntry(
      id: 'live_mandi_prices',
      title: 'Live Mandi Prices',
      subtitle: 'Cached & official market rates.',
      icon: Icons.currency_rupee_rounded,
      destination: PrimaryNavDestination.marketplace,
    ),
    AppFeatureEntry(
      id: 'cold_storage_finder',
      title: 'Cold Storage Finder',
      subtitle: 'Nearby storage capacity.',
      icon: Icons.ac_unit_rounded,
      destination: PrimaryNavDestination.marketplace,
    ),
    AppFeatureEntry(
      id: 'worker_hiring',
      title: 'Worker Hiring',
      subtitle: 'Hire local farm workers.',
      icon: Icons.badge_outlined,
      destination: PrimaryNavDestination.marketplace,
    ),
    AppFeatureEntry(
      id: 'my_transactions',
      title: 'My Transactions',
      subtitle: 'Track requests and statuses.',
      icon: Icons.receipt_long_outlined,
      destination: PrimaryNavDestination.marketplace,
    ),
  ];

  static const List<AppFeatureEntry> moreFeatures = <AppFeatureEntry>[
    AppFeatureEntry(
      id: 'knowledge_hub',
      title: 'Knowledge Hub',
      subtitle: 'Crops, guides, and videos.',
      icon: Icons.menu_book_outlined,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'finance_and_loans',
      title: 'Finance and Loans',
      subtitle: 'Ledger, EMI, and affordability.',
      icon: Icons.account_balance_wallet_outlined,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'sustainability_dashboard',
      title: 'Sustainability Dashboard',
      subtitle: 'Waste recycled and impact.',
      icon: Icons.eco_outlined,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'agent_activity',
      title: 'AI Agent Activity',
      subtitle: 'Orchestrator & approval logs.',
      icon: Icons.history_rounded,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'cloud_sync',
      title: 'Cloud Synchronization',
      subtitle: 'Offline queue & Supabase sync.',
      icon: Icons.cloud_sync_outlined,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'settings',
      title: 'Settings',
      subtitle: 'Language, theme, and alerts.',
      icon: Icons.settings_outlined,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'help_and_support',
      title: 'Help and Support',
      subtitle: 'Guidance & troubleshooting.',
      icon: Icons.help_outline_rounded,
      destination: PrimaryNavDestination.more,
    ),
    AppFeatureEntry(
      id: 'about_krishiveda',
      title: 'About KRISHIVEDA',
      subtitle: 'Version & architecture.',
      icon: Icons.info_outline_rounded,
      destination: PrimaryNavDestination.more,
    ),
  ];

  static List<AppFeatureEntry> get allPrimaryFeatures => <AppFeatureEntry>[
        ...homeEssentials,
        ...myFarmFeatures,
        ...communityFeatures,
        ...marketplaceFeatures,
        ...moreFeatures,
      ];

  /// Returns any duplicate feature IDs across primary navigation sections.
  static List<String> findDuplicateFeatureIds() {
    final Set<String> seen = <String>{};
    final List<String> duplicates = <String>[];
    for (final AppFeatureEntry entry in allPrimaryFeatures) {
      if (!seen.add(entry.id)) {
        duplicates.add(entry.id);
      }
    }
    return duplicates;
  }
}
