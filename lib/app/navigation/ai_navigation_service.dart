import 'package:flutter/material.dart';

import '../../data/models/farm_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';
import '../../features/ai_companion/presentation/orchestrator_controller.dart';
import '../../features/crop/presentation/screens/crop_disease_detection_screen.dart';
import '../../features/crop/presentation/screens/my_crops_screen.dart';
import '../../features/farm/presentation/screens/water_irrigation_screen.dart';
import '../../features/home/presentation/dashboard_controller.dart';
import '../../features/marketplace/presentation/screens/marketplace_tab.dart';
import '../../features/marketplace/presentation/screens/waste_marketplace_screen.dart';
import '../../features/services/presentation/screens/equipment_and_storage_screen.dart';
import '../../features/services/presentation/screens/finance_loans_screen.dart';
import '../../features/services/presentation/screens/knowledge_hub_screen.dart';
import '../../features/services/presentation/screens/services_hub_screens.dart';

/// Validated, allowlisted AI navigation service preserving navigation history
/// and working back buttons. Never allows unrestricted route strings.
abstract final class AiNavigationService {
  static const Set<String> allowlistedRoutes = <String>{
    'my_crop',
    'crop_disease',
    'agri_equipment',
    'waste_to_value',
    'smart_irrigation',
    'government_schemes',
    'marketplace',
    'finance_loans',
    'knowledge_hub',
    'mandi_prices',
    'go_back',
  };

  static bool isAllowed(String routeId) => allowlistedRoutes.contains(routeId);

  /// Opens an allowlisted application screen and awaits return so the voice
  /// assistant can restore its conversation context cleanly.
  static Future<bool> openScreen({
    required BuildContext context,
    required String routeId,
    required DashboardController dashboardController,
    OrchestratorController? orchestratorController,
    SqliteMarketplaceRepository? marketplaceRepository,
    FinanceRepository? financeRepository,
    SqliteServicesRepository? servicesRepository,
    Map<String, Object?> params = const <String, Object?>{},
  }) async {
    if (!isAllowed(routeId)) return false;

    if (routeId == 'go_back') {
      return Navigator.of(context).maybePop();
    }

    Widget? destination;
    switch (routeId) {
      case 'my_crop':
        destination = MyCropsScreen(
          dashboardController: dashboardController,
          initialFarmId: params['farm_id'] as String?,
        );
      case 'crop_disease':
        destination = CropDiseaseDetectionScreen(
          dashboardController: dashboardController,
        );
      case 'agri_equipment':
        if (marketplaceRepository != null) {
          destination = EquipmentAndStorageScreen(
            marketplaceRepository: marketplaceRepository,
            dashboardController: dashboardController,
            initialTabIndex: 0,
          );
        }
      case 'waste_to_value':
        if (marketplaceRepository != null) {
          destination = WasteMarketplaceScreen(
            marketplaceRepository: marketplaceRepository,
            dashboardController: dashboardController,
            orchestratorController: orchestratorController,
          );
        }
      case 'smart_irrigation':
        final List<Farm> farms = dashboardController.state.activeFarms;
        if (farms.isNotEmpty) {
          destination = WaterIrrigationScreen(
            dashboardController: dashboardController,
            farm: farms.first,
          );
        }
      case 'government_schemes':
        if (servicesRepository != null) {
          destination = SchemesAndInsuranceScreen(
            servicesRepository: servicesRepository,
            dashboardController: dashboardController,
            initialSchemeCode: params['scheme_code'] as String?,
          );
        }
      case 'mandi_prices':
        if (servicesRepository != null) {
          destination = MandiAndKnowledgeScreen(
            servicesRepository: servicesRepository,
            initialCommodity: params['commodity'] as String?,
          );
        }
      case 'marketplace':
        destination = Scaffold(
          appBar: AppBar(title: const Text('Marketplace')),
          body: MarketplaceTab(
            marketplaceRepository: marketplaceRepository,
            servicesRepository: servicesRepository,
            dashboardController: dashboardController,
            orchestratorController: orchestratorController,
          ),
        );
      case 'finance_loans':
        if (financeRepository != null && servicesRepository != null) {
          destination = FinanceLoansScreen(
            financeRepository: financeRepository,
            servicesRepository: servicesRepository,
            dashboardController: dashboardController,
          );
        }
      case 'knowledge_hub':
        destination = const KnowledgeHubScreen();
    }

    if (destination == null) return false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => destination!),
    );
    return true;
  }
}
