# Marketplace & Agent Integration (Phase 9)

- **Tools Added (`tool_registry.dart`):** `create_waste_listing_draft`, `create_produce_listing_draft`, `read_waste_listings`, `read_buyer_requirements`, `read_equipment_listings`, `read_cold_storage_listings`.
- **End-to-End Waste-to-Wealth Flow:** `HarvestRecord` (`recoverableWasteKg > 0`) → `CropIntelligenceAgent` + `ResourceSustainabilityAgent` + `MarketTradeAgent` + `FinanceRiskAgent` → `MasterAiOrchestrator` proposes `create_waste_listing_draft` (`awaiting_approval`) → Farmer approves → SQLite `waste_listings` + `sync_queue_items` + `agent_activities` updated atomically.
