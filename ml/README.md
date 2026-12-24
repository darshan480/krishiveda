# KRISHIVEDA ML Pipeline (Phase 8)

Reproducible Python training, evaluation, and mobile export scripts for:
1. **Crop Disease Detection** (`MobileNetV3Small` -> TFLite `.tflite` + `metadata.json` + `labels.txt`)
2. **Crop Recommendation** (`RandomForestClassifier` -> compact decision-tree `rf_model.json` for zero-server offline Dart inference)

## Setup
```powershell
python -m venv ml/.venv
ml\.venv\Scripts\Activate.ps1
pip install -r ml/requirements.txt
```

Raw datasets (`ml/datasets/`) and virtual environments (`ml/.venv/`) are excluded from Git.
