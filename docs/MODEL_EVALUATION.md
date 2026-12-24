# ML Model Evaluation Summary (Phase 8)

| Model | Dataset | Samples | Classes | Test Accuracy | Macro F1 | Mobile Size |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| Crop Recommendation RF | `Crop_recommendation.csv` | 2,200 (1,760 / 440) | 22 | **99.77%** | **0.9977** | 177.3 KB |
| Plant Disease TFLite | PlantVillage (Apache-2.0) | Pretrained | 38 | Controlled PlantVillage | — | 11.04 MB |

- Real-world field photographs often differ from controlled PlantVillage studio lighting; low-confidence (`< 55%`) and uncertain (`< 40%`) thresholds + expert confirmation prompts are enforced in UI and `CropIntelligenceAgent`.
