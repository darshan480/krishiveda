# Personalized Prediction Engine (Phase 8)

**Location:** `lib/core/ml/services/personalized_prediction_engine.dart`

Combines:
1. `DiseaseTfliteService` (on-device image classification)
2. `CropRfInferenceService` (on-device Random Forest)
3. `FarmContextService` (`DigitalFarmContextBundle`)
4. `CropIntelligenceAgent` + `AgriculturalKnowledgeBase` (rule-based agronomy)

Every `PersonalizedPredictionReport` explicitly tags its `PredictionMethod` (`trained_ml_model`, `rule_based_assessment`, `mathematical_calculation`, or `hybrid_assessment`) and surfaces `missingDataFields` honestly.
