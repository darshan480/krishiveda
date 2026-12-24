# KRISHIVEDA — Crop & Task Management (Phase 5)

**Status:** Implemented (SQLite Schema v3)  
**Branch:** `feature/app-ui`

## 1. Crop Lifecycle (`CropRecord`)

Each crop belongs to a `Farm`, `FarmPlot`, and `ownerId`:
- Required: `cropName`, `sowingDate`, `farmId`, `plotId`.
- Optional: `variety`, `expectedHarvestDate` (validated `>= sowingDate`), `cultivatedArea` (`> 0`), `areaUnit`, `season` (`kharif`, `rabi`, `zaid`, `other`), `growthStage`, `status` (`planned`, `active`, `harvested`, `failed`, `archived`), `estimatedYieldKg`, `previousCropName`, `notes`.
- Historical crops (`harvested`, `failed`, `archived`) are preserved for future crop rotation and yield intelligence.

## 2. Crop Child Records

- **Growth Tracking (`CropGrowthRecord`):** Records actual farmer observations (`growthStage`, `plantCondition`, `heightCm`, `observedAt`, `notes`) displayed as a chronological timeline.
- **Disease & Treatment History (`CropDiseaseRecord`, `CropTreatmentRecord`):**
  - Manual entries default to `detectionSource = 'manual'` and `diagnosisStatus = 'farmer_reported'` so farmer-reported symptoms are never confused with verified lab or ML diagnoses.
  - Automated TFLite image screening is reserved for Phase 8 (Archana).
  - Treatment records store farmer-logged inputs (`organic`, `fertilizer`, `pesticide`, `fungicide`, `bio_control`) without generating automated chemical dosage prescriptions.
- **Harvest Records (`HarvestRecord`):** Records `quantityKg`, `marketableQuantity`, `recoverableWasteKg`, and `unusableWasteKg`. Enforces `marketableQuantity + recoverableWasteKg + unusableWasteKg <= quantityKg`. Feeds future Produce and Waste-to-Wealth marketplaces only upon explicit user approval.

## 3. Daily Farming Tasks (`FarmingTask`)

- Views: **Today**, **Upcoming**, **Overdue**, **Completed**, **Archived**.
- Categories: `irrigation`, `fertilization`, `crop_inspection`, `disease_monitoring`, `harvesting`, `soil_testing`, `equipment_maintenance`, `other`.
- Priorities: `low`, `medium`, `high`, `urgent`.
- `isAgentSuggested` clearly distinguishes manual farmer tasks from future Farm Operations Agent suggestions.

## 4. Implemented Screens

- `MyCropsScreen`: Search by crop/variety, filter by farm and status.
- `CropFormScreen`: Add/edit crop records bound to valid farms and plots.
- `CropDetailScreen`: 4-tab view (Overview, Growth Timeline, Health/Disease & Treatment, Harvest).
- `FarmingTasksScreen`: 5-tab task manager with complete, edit, reschedule, and archive actions.
