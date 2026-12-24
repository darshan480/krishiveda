# KRISHIVEDA — Six Specialized AI Agents (Phase 7)

All 6 specialized agents extend `SpecializedKrishivedaAgent` (`lib/agents/specialized/specialized_agent_base.dart`) and implement `KrishivedaAgent`, returning structured `AgentResult`s backed by `DigitalFarmContextBundle` and `AgriculturalKnowledgeBase`.

| Agent | File | Offline Ready | Primary Focus |
| :--- | :--- | :--- | :--- |
| Crop Intelligence Agent | `crop_intelligence_agent.dart` | Yes | Crop suitability, rotation, disease risk indicators, growth & harvest planning |
| Weather & Water Agent | `weather_water_agent.dart` | Yes (cache) | Rainfall risk, irrigation postponement, moisture & conservation |
| Market & Trade Agent | `market_trade_agent.dart` | Partial (matching only) | Transparent buyer matching; awaits Gauri's market/storage repos |
| Finance & Risk Agent | `finance_risk_agent.dart` | Yes | Integer-paise income/expense/profit, EMI math; awaits scheme repo |
| Resource & Sustainability Agent | `resource_sustainability_agent.dart` | Yes | Waste-to-Wealth safety & pathways, revenue estimates, equipment/sustainability |
| Farm Operations Agent | `farm_operations_agent.dart` | Yes | Daily task prioritization, duplicate prevention, approval-gated task creation |
