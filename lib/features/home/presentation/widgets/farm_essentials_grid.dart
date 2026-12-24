import 'package:flutter/material.dart';

import '../../../../app/navigation/feature_registry.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/farm_model.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../crop/presentation/screens/crop_disease_detection_screen.dart';
import '../../../crop/presentation/screens/my_crops_screen.dart';
import '../../../farm/presentation/screens/water_irrigation_screen.dart';
import '../../../integrations/presentation/module_placeholder_screen.dart';
import '../../../marketplace/presentation/screens/waste_marketplace_screen.dart';
import '../../../services/presentation/screens/equipment_and_storage_screen.dart';
import '../../../services/presentation/screens/services_hub_screens.dart';
import '../dashboard_controller.dart';
import 'farm_essential_icon.dart';

/// Prominent, spacious 2-column x 3-row horizontal "Farm Essentials" grid
/// driven by [AppFeatureRegistry.homeEssentials].
class FarmEssentialsGrid extends StatelessWidget {
  const FarmEssentialsGrid({
    super.key,
    required this.dashboardController,
    required this.onOpenMyFarmTab,
    this.orchestratorController,
    this.marketplaceRepository,
    this.servicesRepository,
  });

  final DashboardController dashboardController;
  final VoidCallback onOpenMyFarmTab;
  final OrchestratorController? orchestratorController;
  final SqliteMarketplaceRepository? marketplaceRepository;
  final SqliteServicesRepository? servicesRepository;

  String _visibleTitle(AppFeatureEntry entry) {
    if (entry.id == 'government_schemes') return 'Govt. Schemes';
    return entry.title;
  }

  void _handleTap(BuildContext context, AppFeatureEntry entry) {
    switch (entry.id) {
      case 'agri_equipment':
        if (marketplaceRepository != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EquipmentAndStorageScreen(
                marketplaceRepository: marketplaceRepository!,
                dashboardController: dashboardController,
                initialTabIndex: 0,
              ),
            ),
          );
          return;
        }
      case 'crop_disease':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CropDiseaseDetectionScreen(
              dashboardController: dashboardController,
            ),
          ),
        );
        return;
      case 'my_crop':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                MyCropsScreen(dashboardController: dashboardController),
          ),
        );
        return;
      case 'waste_to_value':
        if (marketplaceRepository != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WasteMarketplaceScreen(
                marketplaceRepository: marketplaceRepository!,
                dashboardController: dashboardController,
                orchestratorController: orchestratorController,
              ),
            ),
          );
          return;
        }
      case 'smart_irrigation':
        final List<Farm> farms = dashboardController.state.activeFarms;
        if (farms.isEmpty) {
          onOpenMyFarmTab();
        } else {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WaterIrrigationScreen(
                dashboardController: dashboardController,
                farm: farms.first,
              ),
            ),
          );
        }
        return;
      case 'government_schemes':
        if (servicesRepository != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SchemesAndInsuranceScreen(
                servicesRepository: servicesRepository!,
                dashboardController: dashboardController,
              ),
            ),
          );
          return;
        }
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModulePlaceholderScreen(
          title: entry.title,
          description: entry.subtitle,
          ownerLabel: 'KRISHIVEDA Module',
          icon: entry.icon,
          offlineReady: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardBg = isDark ? AppColors.darkCard : AppColors.cardBackground;
    final Color mintBg = isDark ? AppColors.darkMint : AppColors.lightMint;
    final Color borderColor =
        isDark ? AppColors.darkBorder : const Color(0xFFD9E4DD);
    final Color primaryText =
        isDark ? AppColors.darkPrimaryText : AppColors.primaryText;
    final Color subtitleText =
        isDark ? AppColors.darkSecondaryText : const Color(0xFF526058);

    const List<AppFeatureEntry> entries = AppFeatureRegistry.homeEssentials;
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final double cardHeight = (screenHeight * 0.135).clamp(110.0, 124.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Farm Essentials',
          style: TextStyle(
            fontSize: 17.5,
            fontWeight: FontWeight.w700,
            color: primaryText,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 10,
            mainAxisExtent: cardHeight,
          ),
          itemBuilder: (BuildContext context, int index) {
            final AppFeatureEntry entry = entries[index];
            return Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: borderColor, width: 1.1),
                boxShadow: isDark
                    ? null
                    : const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x0A17251D),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _handleTap(context, entry),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: mintBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: FarmEssentialIcon(
                              featureId: entry.id,
                              size: 36,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _visibleTitle(entry),
                                softWrap: true,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: primaryText,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.subtitle,
                                softWrap: true,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: subtitleText,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
