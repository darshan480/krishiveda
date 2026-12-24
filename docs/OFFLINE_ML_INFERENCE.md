# Offline ML Inference Architecture (Phase 8)

- **Disease Classification (`DiseaseTfliteService`):** Loads bundled `.tflite`, `labels.txt`, and `metadata.json` from `assets/models/disease/`. Runs image decoding, `224x224` resize, and `[0, 1]` float32 normalization in a background `Isolate` (`DiseaseImagePreprocessor.preprocessAsync`) so the UI never freezes.
- **Crop Recommendation (`CropRfInferenceService`):** Evaluates `assets/models/crop_recommendation/rf_model.json` directly in Dart with zero Python server or internet dependency.
