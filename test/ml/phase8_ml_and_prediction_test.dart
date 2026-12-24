import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:krishiveda/agents/base/agent_interface.dart';
import 'package:krishiveda/agents/orchestrator/approval_manager.dart';
import 'package:krishiveda/agents/orchestrator/execution_history_service.dart';
import 'package:krishiveda/agents/orchestrator/master_ai_orchestrator.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/agents/specialized/crop_intelligence_agent.dart';
import 'package:krishiveda/agents/specialized/specialized_agent_registry_factory.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/ml/inference/crop_rf_inference_service.dart';
import 'package:krishiveda/core/ml/inference/disease_tflite_service.dart';
import 'package:krishiveda/core/ml/models/ml_prediction_models.dart';
import 'package:krishiveda/core/ml/preprocessing/image_preprocessor.dart';
import 'package:krishiveda/core/ml/services/personalized_prediction_engine.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_audit_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_soil_water_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_weather_cache_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const Uuid uuid = Uuid();

  test('Image preprocessing produces 224x224x3 float32 [0,1] and rejects invalid bytes', () {
    final img.Image sample = img.Image(width: 64, height: 48);
    img.fill(sample, color: img.ColorRgb8(255, 128, 0));
    final Uint8List pngBytes = Uint8List.fromList(img.encodePng(sample));

    final Float32List tensor = DiseaseImagePreprocessor.preprocessSync(pngBytes);
    expect(tensor.length, 224 * 224 * 3);
    expect(tensor[0], closeTo(1.0, 0.01));
    expect(tensor[1], closeTo(128.0 / 255.0, 0.02));
    expect(tensor[2], closeTo(0.0, 0.01));

    expect(
      () => DiseaseImagePreprocessor.preprocessSync(Uint8List(0)),
      throwsFormatException,
    );
    expect(
      () => DiseaseImagePreprocessor.preprocessSync(Uint8List.fromList(<int>[1, 2, 3, 4])),
      throwsFormatException,
    );
  });

  test('Disease output parsing handles top-K, low confidence, uncertain & healthy labels', () {
    final List<String> labels = <String>[
      'tomato early blight',
      'tomato healthy',
      'potato late blight',
    ];
    final DiseasePredictionResult confident =
        DiseaseTfliteService.buildResultFromProbabilities(
      probabilities: <double>[0.85, 0.10, 0.05],
      labels: labels,
      supportedCrops: const <String>['Tomato', 'Potato'],
    );
    expect(confident.success, true);
    expect(confident.topPrediction!.cropName, 'Tomato');
    expect(confident.topPrediction!.isHealthy, false);
    expect(confident.isLowConfidence, false);

    final DiseasePredictionResult lowConf =
        DiseaseTfliteService.buildResultFromProbabilities(
      probabilities: <double>[0.35, 0.33, 0.32],
      labels: labels,
      supportedCrops: const <String>['Tomato', 'Potato'],
    );
    expect(lowConf.isLowConfidence, true);
    expect(lowConf.isUncertain, true);

    final DiseasePredictionResult healthy =
        DiseaseTfliteService.buildResultFromProbabilities(
      probabilities: <double>[0.05, 0.90, 0.05],
      labels: labels,
      supportedCrops: const <String>['Tomato', 'Potato'],
    );
    expect(healthy.topPrediction!.isHealthy, true);
  });

  test('Crop Random Forest asset matches Python held-out predictions 100% and validates inputs', () {
    final File modelFile =
        File('assets/models/crop_recommendation/rf_model.json');
    final File vectorsFile =
        File('ml/evaluation/crop_rf_test_vectors.json');
    expect(modelFile.existsSync(), true);
    expect(vectorsFile.existsSync(), true);

    final CropRfInferenceService rf = CropRfInferenceService();
    rf.loadFromJsonString(modelFile.readAsStringSync());

    final List<dynamic> vectors =
        jsonDecode(vectorsFile.readAsStringSync()) as List<dynamic>;
    expect(vectors.length, 25);

    for (final dynamic item in vectors) {
      final Map<String, dynamic> v = item as Map<String, dynamic>;
      final List<dynamic> f = v['features'] as List<dynamic>;
      final CropRecommendationResult res = rf.predict(
        nitrogenKgHa: (f[0] as num).toDouble(),
        phosphorusKgHa: (f[1] as num).toDouble(),
        potassiumKgHa: (f[2] as num).toDouble(),
        temperatureC: (f[3] as num).toDouble(),
        humidityPct: (f[4] as num).toDouble(),
        ph: (f[5] as num).toDouble(),
        rainfallMm: (f[6] as num).toDouble(),
      );
      expect(res.success, true);
      expect(res.candidates.first.cropName, v['expected_python_pred']);
    }

    // Missing input handling
    final CropRecommendationResult missing = rf.predict(
      nitrogenKgHa: 90,
      phosphorusKgHa: null,
      potassiumKgHa: 40,
      temperatureC: 25,
      humidityPct: 80,
      ph: 6.5,
      rainfallMm: 200,
    );
    expect(missing.success, false);
    expect(missing.missingInputs, contains('phosphorus_kg_ha'));

    // Invalid pH
    final CropRecommendationResult badPh = rf.predict(
      nitrogenKgHa: 90,
      phosphorusKgHa: 40,
      potassiumKgHa: 40,
      temperatureC: 25,
      humidityPct: 80,
      ph: 15.0,
      rainfallMm: 200,
    );
    expect(badPh.success, false);
  });

  test('PersonalizedPredictionEngine, Multi-Agent Disease Workflow, Persistence & Isolation', () async {
    final Directory tempDir =
        await Directory.systemTemp.createTemp('krishiveda_p8_');
    final SqliteDatabaseService dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDir.path, 'phase8.db'),
    );
    await dbService.initialize();

    try {
      final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
      final SqliteFarmRepository farmRepo = SqliteFarmRepository(dbService);
      final SqlitePlotRepository plotRepo = SqlitePlotRepository(dbService);
      final SqliteSoilAndWaterRepository swRepo =
          SqliteSoilAndWaterRepository(dbService);
      final SqliteCropRepository cropRepo = SqliteCropRepository(dbService);
      final SqliteTaskRepository taskRepo = SqliteTaskRepository(dbService);
      final SqliteFinanceRepository finRepo = SqliteFinanceRepository(dbService);
      final SqliteAgentActivityRepository actRepo =
          SqliteAgentActivityRepository(dbService);
      final SqliteAgentAuditRepository auditRepo =
          SqliteAgentAuditRepository(dbService);

      final String uid = uuid.v4();
      final String otherId = uuid.v4();
      await userRepo.createUser(
        UserModel(
          id: uid,
          ownerId: uid,
          fullName: 'Darshan',
          email: 'd@krishiveda.test',
        ),
      );
      await userRepo.createUser(
        UserModel(
          id: otherId,
          ownerId: otherId,
          fullName: 'Other',
          email: 'o@krishiveda.test',
        ),
      );

      final Farm farm = await farmRepo.createFarm(
        Farm(
          ownerId: uid,
          name: 'Nashik Plot',
          locationName: 'Nashik',
          totalArea: 3,
          soilType: 'Black soil',
        ),
      );
      final FarmPlot plot = await plotRepo.createPlot(
        FarmPlot(ownerId: uid, farmId: farm.id, name: 'P1', area: 1),
      );
      await swRepo.saveSoilProfile(
        SoilProfile(
          ownerId: uid,
          farmId: farm.id,
          soilType: 'Black soil',
          ph: 6.5,
          nitrogenKgHa: 85,
          phosphorusKgHa: 45,
          potassiumKgHa: 40,
        ),
      );
      final CropRecord crop = await cropRepo.createCropRecord(
        CropRecord(
          ownerId: uid,
          farmId: farm.id,
          plotId: plot.id,
          cropName: 'Tomato',
          sowingDate: DateTime(2026, 7, 1),
          growthStage: 'flowering',
        ),
      );

      final FarmContextService contextService = FarmContextService(
        userRepository: userRepo,
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        soilAndWaterRepository: swRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: finRepo,
      );

      // PersonalizedPredictionEngine falls back cleanly if weather missing,
      // and uses Hybrid ML when all 7 features are supplied
      final CropRfInferenceService rf = CropRfInferenceService();
      rf.loadFromJsonString(
        File('assets/models/crop_recommendation/rf_model.json')
            .readAsStringSync(),
      );
      final PersonalizedPredictionEngine engine = PersonalizedPredictionEngine(
        diseaseService: DiseaseTfliteService(),
        cropRfService: rf,
        cropIntelligenceAgent: CropIntelligenceAgent(),
      );
      final DigitalFarmContextBundle bundle = await contextService.buildContext(
        userId: uid,
        activeRoleId: 'farmer',
        isOffline: true,
        farmId: farm.id,
      );

      final PersonalizedPredictionReport fallbackReport =
          await engine.recommendCrops(contextBundle: bundle);
      expect(fallbackReport.method, PredictionMethod.ruleBasedAssessment);

      final PersonalizedPredictionReport hybridReport =
          await engine.recommendCrops(
        contextBundle: bundle,
        temperatureOverride: 24,
        humidityOverride: 80,
        rainfallOverride: 200,
      );
      expect(hybridReport.method, PredictionMethod.hybridAssessment);
      expect(hybridReport.cropResult!.success, true);

      // Multi-Agent Disease Workflow with mocked ML result
      final ToolExecutor toolExecutor = ToolExecutor(
        createDefaultToolRegistry(
          farmRepository: farmRepo,
          plotRepository: plotRepo,
          cropRepository: cropRepo,
          taskRepository: taskRepo,
          financeRepository: finRepo,
          agentActivityRepository: actRepo,
          agentAuditRepository: auditRepo,
          notificationRepository: SqliteNotificationRepository(dbService),
          weatherCacheRepository: SqliteWeatherCacheRepository(dbService),
        ),
      );
      final ApprovalManager approvalManager = ApprovalManager(
        auditRepository: auditRepo,
        activityRepository: actRepo,
        toolExecutor: toolExecutor,
      );
      final ExecutionHistoryService historyService = ExecutionHistoryService(
        activityRepository: actRepo,
        auditRepository: auditRepo,
      );
      final MasterAiOrchestrator orchestrator = MasterAiOrchestrator(
        farmContextService: contextService,
        agentRegistry: createPopulatedAgentRegistry(),
        toolExecutor: toolExecutor,
        approvalManager: approvalManager,
        historyService: historyService,
      );

      const DiseasePredictionResult mlResult = DiseasePredictionResult(
        success: true,
        modelVersion: '1.0.0-apache2-plantvillage',
        predictions: <DiseasePredictionClass>[
          DiseasePredictionClass(
            rawLabel: 'tomato early blight',
            cropName: 'Tomato',
            conditionName: 'early blight',
            confidence: 0.88,
            isHealthy: false,
          ),
        ],
        supportedCrops: <String>['Tomato'],
        latencyMs: 32,
      );

      final OrchestrationResponse resp = await orchestrator.handleUserRequest(
        userId: uid,
        activeRoleId: 'farmer',
        requestText: 'Analyze this crop disease prediction and propose follow-up task',
        isOffline: true,
        farmId: farm.id,
        extraMetadata: <String, Object?>{'diseasePrediction': mlResult},
      );
      expect(
        resp.agentResults.any(
          (AgentResult r) =>
              r.domain == AgentDomain.cropIntelligence &&
              r.summary.contains('88.0%'),
        ),
        true,
      );
      expect(resp.pendingAction, isNotNull);

      final ApprovalOutcome approved = await approvalManager.approveAction(
        actionId: resp.pendingAction!.id,
        ownerId: uid,
      );
      expect(approved.status, 'executed');
      expect((await taskRepo.listByOwner(uid)).length, 1);

      // Save ML prediction to CropDiseaseRecord & verify ownership isolation
      await cropRepo.addDiseaseRecord(
        CropDiseaseRecord(
          ownerId: uid,
          cropRecordId: crop.id,
          diseaseName: 'Tomato: early blight',
          confidenceScore: 0.88,
          detectionSource: 'tflite_local:1.0.0-apache2-plantvillage',
          diagnosisStatus: 'ml_screening_unverified',
        ),
      );
      expect((await cropRepo.listDiseasesForCrop(crop.id, ownerId: uid)).length, 1);
      expect(
        await cropRepo.listDiseasesForCrop(crop.id, ownerId: otherId),
        isEmpty,
      );
    } finally {
      await dbService.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
