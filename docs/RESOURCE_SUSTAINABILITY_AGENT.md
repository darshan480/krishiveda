# Resource & Sustainability Agent (Phase 7)

**Location:** `lib/agents/specialized/resource_sustainability_agent.dart`

- **Waste-to-Wealth:** Classifies recorded `HarvestRecord.recoverableWasteKg` and recommends composting, vermicomposting, biomass briquettes, or anaerobic biogas.
- **Safety Gate:** Blocks contaminated or diseased agricultural waste from animal feed, food, or raw field mulching (`SAFETY BLOCK`); requests contamination status when unknown.
- **Revenue & Impact:** Computes gross revenue only when a unit price is explicitly provided (distinguishing gross revenue from profit) and reports recorded recoverable waste without inventing CO2 offsets.
