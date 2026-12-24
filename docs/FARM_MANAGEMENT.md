# KRISHIVEDA — Farm Management Architecture (Phase 5)

**Status:** Implemented (SQLite Schema v3)  
**Branch:** `feature/app-ui`

## 1. Overview

The Farm Management module provides offline-first, owner-isolated management of multiple farms, individual plots, soil profiles, water sources, and irrigation profiles. All mutations persist to local SQLite (`krishiveda.db`, v3) and enqueue atomic `SyncQueueItem` entries for future cloud synchronization.

## 2. Land Measurement & Conversion (`lib/core/utils/area_converter.dart`)

Supported measurement units:
- `acre` (4,046.8564224 m²)
- `hectare` (10,000.0 m²)
- `sqm` (1.0 m²)
- `guntha` (101.17141056 m², 1 acre = 40 guntha)

`AreaConverter.convert(value, fromUnit, toUnit)` normalizes via square meters so total farm area and combined plot area checks remain consistent regardless of mixed units.

## 3. Core Entities & Validation

- **Farm (`farms`):** Name, location/village, district, state, optional GPS (`latitude` in `[-90, 90]`, `longitude` in `[-180, 180]`), positive `totalArea`, `areaUnit`, `farmingMethod`, `ownershipType`, optional `photoPath`, `notes`, `isArchived`.
- **FarmPlot (`farm_plots`):** Bound to `farmId` and `ownerId`. `SqlitePlotRepository` verifies parent farm ownership and rejects plots whose combined non-archived area exceeds `farm.totalArea` (in m²).
- **SoilProfile (`soil_profiles`):** Soil type (Black, Red, Alluvial, Laterite, Sandy, Clay, Loamy, Other), optional pH (`0.0..14.0`), NPK (`kg/ha`), moisture (`0..100%`), organic carbon, test date, and notes. Unknown values remain `null` and are never fabricated.
- **WaterSource (`water_sources`):** Borewell, Open well, Canal, River, Farm pond, Rainwater harvesting, Other; availability status (`perennial`, `seasonal`, `scarce`); capacity.
- **IrrigationProfile (`irrigation_profiles`):** Drip, Sprinkler, Flood, Furrow, Rainfed, Other; last/planned irrigation dates; measured water usage (liters).

## 4. Implemented Screens

- `MyFarmTab`: Real SQLite farm statistics (active farms, total acres, active plots, active crops), farm selector, search & archived filter, upcoming harvests, and quick links to Crops and Daily Tasks.
- `FarmFormScreen`: Create and edit farms with all units, GPS coordinates, method, ownership, soil, water, and notes.
- `FarmDetailScreen`: View, edit, archive/restore, delete farm; manage plots (add, edit, archive, delete) with area validation; navigate to Soil Profile, Water & Irrigation, and Crops.
- `SoilProfileScreen`: View and record soil profiles with pH/moisture validation.
- `WaterIrrigationScreen`: View and record water sources and irrigation profiles.
