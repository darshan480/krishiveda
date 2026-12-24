# Crop Recommendation Model (Phase 8)

- **Algorithm:** 25-tree Gini-impurity Random Forest Classifier (`ml/training/train_crop_recommendation.py`), exported to `assets/models/crop_recommendation/rf_model.json` (177.3 KB).
- **Features (7):** `N` (kg/ha), `P` (kg/ha), `K` (kg/ha), `temperature` (°C), `humidity` (%), `ph` (0–14), `rainfall` (mm).
- **Supported Classes:** 22 crops (`apple`, `banana`, `blackgram`, `chickpea`, `coconut`, `coffee`, `cotton`, `grapes`, `jute`, `kidneybeans`, `lentil`, `maize`, `mango`, `mothbeans`, `mungbean`, `muskmelon`, `orange`, `papaya`, `pigeonpeas`, `pomegranate`, `rice`, `watermelon`).
- **Evaluation:** Stratified 80/20 split (1,760 train / 440 test) -> **Test Accuracy: 0.9977 (99.77%)**, **Macro F1: 0.9977**.
- **Python-to-Dart Consistency:** Verified 25/25 (100%) agreement on held-out test vectors in `phase8_ml_and_prediction_test.dart`.
- **Limitation:** Controlled dataset accuracy does not guarantee real-world field yield; missing inputs trigger rule-based `CropIntelligenceAgent` fallback instead of inventing defaults.
