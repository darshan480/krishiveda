# KRISHIVEDA — Machine Learning Architecture (Phase 8)

- **Python Training & Evaluation (`ml/`):** Reproducible scripts (`ml/training/train_crop_recommendation.py`, `ml/training/train_disease_model.py`) with evaluation artifacts in `ml/evaluation/`.
- **Mobile Assets (`assets/models/`):**
  - `assets/models/disease/plant_disease_model.tflite` (11.04 MB, Apache-2.0, 38 PlantVillage classes) + `labels.txt` + `metadata.json`.
  - `assets/models/crop_recommendation/rf_model.json` (177.3 KB, 25-tree Random Forest, 22 crops) + `metadata.json`.
- **Flutter Inference (`lib/core/ml/`):**
  - `DiseaseImagePreprocessor` (isolate-offloaded `224x224` RGB `[0, 1]` float32 preprocessing).
  - `DiseaseTfliteService` (`tflite_flutter ^0.12.1`).
  - `CropRfInferenceService` (zero-server Dart Random Forest evaluator).
  - `PersonalizedPredictionEngine` (hybrid ML + rule-based `CropIntelligenceAgent`).
