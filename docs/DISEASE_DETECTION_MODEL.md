# Crop Disease Detection Model (Phase 8)

- **Model Asset:** `assets/models/disease/plant_disease_model.tflite` (11,572,700 bytes / ~11.04 MB).
- **Source & License:** `obeshor/Plant-Diseases-Detector` (Apache License 2.0, Copyright 2019 Yannick Serge Obam), trained on PlantVillage (38 classes across 14 crops including Tomato, Potato, Maize, Apple, Grape, Pepper, Soybean).
- **Input Contract:** `224x224x3` RGB `float32`, normalized via `(pixel / 255.0)` (`IMAGE_MEAN = 0`, `IMAGE_STD = 255.0`).
- **Safety Thresholds:** Low-confidence warning below `0.55`; uncertain warning below `0.40`. All predictions are stored as `ml_screening_unverified` and never labeled as expert diagnoses.
- **Note on Local Training:** `ml/training/train_disease_model.py` was authored with MD5 deduplication and MobileNetV3Small transfer learning, but local TensorFlow DLL loading on this Windows host was blocked by Application Control (`WinError 4551`), so the evaluated Apache-2.0 pretrained PlantVillage `.tflite` model was integrated directly per Phase 8 guidelines.
