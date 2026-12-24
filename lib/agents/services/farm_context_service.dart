import '../../core/utils/uuid_generator.dart';
import '../../data/models/crop_model.dart';
import '../../data/models/farm_model.dart';
import '../../data/models/task_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';

/// Complete, UI-independent Digital Farm Context bundle consumed by the Master
/// AI Orchestrator and specialized agents without fabricating missing values.
class DigitalFarmContextBundle {
  const DigitalFarmContextBundle({
    required this.agentContext,
    required this.plots,
    required this.soilProfiles,
    required this.waterSources,
    required this.irrigationProfiles,
    required this.activeCrops,
    required this.historicalCrops,
    required this.growthRecords,
    required this.diseaseRecords,
    required this.treatmentRecords,
    required this.harvestHistory,
    required this.upcomingTasks,
    required this.missingDataFields,
  });

  final AgentContext agentContext;
  final List<FarmPlot> plots;
  final List<SoilProfile> soilProfiles;
  final List<WaterSource> waterSources;
  final List<IrrigationProfile> irrigationProfiles;
  final List<CropRecord> activeCrops;
  final List<CropRecord> historicalCrops;
  final List<CropGrowthRecord> growthRecords;
  final List<CropDiseaseRecord> diseaseRecords;
  final List<CropTreatmentRecord> treatmentRecords;
  final List<HarvestRecord> harvestHistory;
  final List<FarmingTask> upcomingTasks;

  /// Explicit indicators of missing agricultural context so agents never guess.
  final List<String> missingDataFields;
}

/// UI-independent service assembling real agricultural context from local
/// SQLite repositories for Archana's Master AI Orchestrator and 6 agents.
class FarmContextService {
  const FarmContextService({
    required this.userRepository,
    required this.farmRepository,
    required this.plotRepository,
    required this.soilAndWaterRepository,
    required this.cropRepository,
    required this.taskRepository,
    required this.financeRepository,
  });

  final UserRepository userRepository;
  final FarmRepository farmRepository;
  final PlotRepository plotRepository;
  final SoilAndWaterRepository soilAndWaterRepository;
  final CropRepository cropRepository;
  final TaskRepository taskRepository;
  final FinanceRepository financeRepository;

  Future<DigitalFarmContextBundle> buildContext({
    required String userId,
    required String activeRoleId,
    required bool isOffline,
    String? farmId,
    String localeCode = 'en',
  }) async {
    final UserModel? user = await userRepository.findById(userId);
    final List<Farm> farms = await farmRepository.listByOwner(userId);
    final Farm? selectedFarm = farmId != null
        ? farms.cast<Farm?>().firstWhere(
              (Farm? f) => f?.id == farmId,
              orElse: () => farms.isEmpty ? null : farms.first,
            )
        : (farms.isEmpty ? null : farms.first);

    final List<String> missing = <String>[];
    if (user == null) missing.add('user_profile');

    if (selectedFarm == null) {
      missing.add('farm');
      return DigitalFarmContextBundle(
        agentContext: AgentContext(
          requestId: UuidGenerator.v4(),
          activeRoleIds: <String>[activeRoleId],
          isOffline: isOffline,
          localeCode: localeCode,
          metadata: <String, Object?>{'missing_data': missing},
        ),
        plots: const <FarmPlot>[],
        soilProfiles: const <SoilProfile>[],
        waterSources: const <WaterSource>[],
        irrigationProfiles: const <IrrigationProfile>[],
        activeCrops: const <CropRecord>[],
        historicalCrops: const <CropRecord>[],
        growthRecords: const <CropGrowthRecord>[],
        diseaseRecords: const <CropDiseaseRecord>[],
        treatmentRecords: const <CropTreatmentRecord>[],
        harvestHistory: const <HarvestRecord>[],
        upcomingTasks: const <FarmingTask>[],
        missingDataFields: missing,
      );
    }

    final List<FarmPlot> plots =
        await plotRepository.listByFarm(selectedFarm.id, ownerId: userId);
    final List<SoilProfile> soilProfiles = await soilAndWaterRepository
        .listSoilProfilesByFarm(selectedFarm.id, ownerId: userId);
    final List<WaterSource> waterSources = await soilAndWaterRepository
        .listWaterSourcesByFarm(selectedFarm.id, ownerId: userId);
    final List<IrrigationProfile> irrigationProfiles =
        await soilAndWaterRepository.listIrrigationProfilesByFarm(
      selectedFarm.id,
      ownerId: userId,
    );

    final List<CropRecord> allCrops =
        await cropRepository.listByFarm(selectedFarm.id, ownerId: userId);
    final List<CropRecord> activeCrops =
        allCrops.where((CropRecord c) => c.status == 'active').toList();
    final List<CropRecord> historicalCrops = allCrops
        .where(
          (CropRecord c) =>
              c.status == 'harvested' || c.status == 'archived',
        )
        .toList();

    final List<CropGrowthRecord> growthRecords = <CropGrowthRecord>[];
    final List<CropDiseaseRecord> diseaseRecords = <CropDiseaseRecord>[];
    final List<CropTreatmentRecord> treatmentRecords = <CropTreatmentRecord>[];
    final List<HarvestRecord> harvestHistory = <HarvestRecord>[];

    for (final CropRecord c in allCrops) {
      growthRecords.addAll(
        await cropRepository.listGrowthRecordsForCrop(c.id, ownerId: userId),
      );
      diseaseRecords.addAll(
        await cropRepository.listDiseasesForCrop(c.id, ownerId: userId),
      );
      treatmentRecords.addAll(
        await cropRepository.listTreatmentsForCrop(c.id, ownerId: userId),
      );
      harvestHistory.addAll(
        await cropRepository.listHarvestsForCrop(c.id, ownerId: userId),
      );
    }

    final List<FarmingTask> allTasks =
        await taskRepository.listByFarm(selectedFarm.id, ownerId: userId);
    final List<FarmingTask> upcomingTasks = allTasks
        .where(
          (FarmingTask t) =>
              !t.isArchived &&
              (t.status == TaskStatus.pending ||
                  t.status == TaskStatus.inProgress),
        )
        .toList();

    final int expensesPaise = await financeRepository.totalExpensesPaiseByFarm(
      selectedFarm.id,
      ownerId: userId,
    );
    final int incomePaise = await financeRepository.totalIncomePaiseByFarm(
      selectedFarm.id,
      ownerId: userId,
    );

    final SoilProfile? latestSoil =
        soilProfiles.isEmpty ? null : soilProfiles.first;
    final IrrigationProfile? latestIrrigation =
        irrigationProfiles.isEmpty ? null : irrigationProfiles.first;

    if (plots.isEmpty) missing.add('farm_plots');
    if (latestSoil == null && selectedFarm.soilType == null) {
      missing.add('soil_profile');
    }
    if (waterSources.isEmpty && selectedFarm.primaryWaterSource == null) {
      missing.add('water_sources');
    }
    if (activeCrops.isEmpty) missing.add('active_crops');
    missing.add('live_weather_feed');

    final CropRecord? primaryCrop =
        activeCrops.isEmpty ? null : activeCrops.first;
    final List<String> recentDiseases = primaryCrop == null
        ? const <String>[]
        : diseaseRecords
            .where((CropDiseaseRecord d) => d.cropRecordId == primaryCrop.id)
            .map((CropDiseaseRecord d) => d.diseaseName)
            .toList();

    final FarmContext farmContext = FarmContext(
      farmId: selectedFarm.id,
      farmName: selectedFarm.name,
      locationName: selectedFarm.locationName,
      totalArea: selectedFarm.totalArea,
      areaUnit: selectedFarm.areaUnit,
      latitude: selectedFarm.latitude,
      longitude: selectedFarm.longitude,
      soilType: latestSoil?.soilType ?? selectedFarm.soilType,
      soilPh: latestSoil?.ph,
      nitrogenKgHa: latestSoil?.nitrogenKgHa,
      phosphorusKgHa: latestSoil?.phosphorusKgHa,
      potassiumKgHa: latestSoil?.potassiumKgHa,
      primaryWaterSource: waterSources.isNotEmpty
          ? waterSources.first.sourceType
          : selectedFarm.primaryWaterSource,
      irrigationMethod: latestIrrigation?.method,
    );

    final CropContext? cropContext = primaryCrop == null
        ? null
        : CropContext(
            cropRecordId: primaryCrop.id,
            farmId: primaryCrop.farmId,
            plotId: primaryCrop.plotId,
            cropName: primaryCrop.cropName,
            variety: primaryCrop.variety,
            sowingDateUtc: primaryCrop.sowingDate,
            growthStage: primaryCrop.growthStage,
            expectedHarvestDateUtc: primaryCrop.expectedHarvestDate,
            previousCropName: primaryCrop.previousCropName,
            estimatedYieldKg: primaryCrop.estimatedYieldKg,
            recentDiseaseNames: recentDiseases,
          );

    final FinancialContext financialContext = FinancialContext(
      farmId: selectedFarm.id,
      totalExpensesPaise: expensesPaise,
      totalIncomePaise: incomePaise,
    );

    final ResourceContext resourceContext = ResourceContext(
      farmId: selectedFarm.id,
      pendingTaskCount: upcomingTasks.length,
      availableWaterSources:
          waterSources.map((WaterSource w) => w.sourceType).toList(),
      estimatedWasteKg: harvestHistory.fold<double>(
        0,
        (double acc, HarvestRecord h) => acc + h.recoverableWasteKg,
      ),
    );

    return DigitalFarmContextBundle(
      agentContext: AgentContext(
        requestId: UuidGenerator.v4(),
        activeRoleIds: <String>[activeRoleId],
        isOffline: isOffline,
        farmId: selectedFarm.id,
        localeCode: localeCode,
        farmContext: farmContext,
        cropContext: cropContext,
        financialContext: financialContext,
        resourceContext: resourceContext,
        metadata: <String, Object?>{'missing_data': missing},
      ),
      plots: plots,
      soilProfiles: soilProfiles,
      waterSources: waterSources,
      irrigationProfiles: irrigationProfiles,
      activeCrops: activeCrops,
      historicalCrops: historicalCrops,
      growthRecords: growthRecords,
      diseaseRecords: diseaseRecords,
      treatmentRecords: treatmentRecords,
      harvestHistory: harvestHistory,
      upcomingTasks: upcomingTasks,
      missingDataFields: missing,
    );
  }
}
