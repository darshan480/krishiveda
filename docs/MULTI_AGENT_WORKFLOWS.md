# Multi-Agent Collaboration Workflows (Phase 7)

1. **Workflow A — Weather & Crop Protection** (`weather_risk`, `irrigation_planning`):
   - `WeatherWaterAgent` checks cached weather & moisture → `CropIntelligenceAgent` evaluates disease/inspection risk using `upstreamResults` → `FarmOperationsAgent` proposes inspection/schedule adjustment → `RecommendationConflictResolver` flags irrigation conflicts.
2. **Workflow B — Harvest to Waste-to-Wealth** (`harvest_planning`, `waste_utilization`):
   - `CropIntelligenceAgent` reviews harvest & growth observations → `ResourceSustainabilityAgent` evaluates `recoverableWasteKg` & safety → `MarketTradeAgent` checks marketplace availability → `FinanceRiskAgent` summarizes ledger & gross revenue when priced.
3. **Workflow C — Personalized Daily Farming Plan** (`daily_farming_tasks`):
   - `CropIntelligenceAgent` + `WeatherWaterAgent` + `FarmOperationsAgent` collaborate to propose prioritized, non-duplicate daily tasks requiring user approval before SQLite creation.
