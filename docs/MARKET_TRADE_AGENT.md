# Market & Trade Agent (Phase 7)

**Location:** `lib/agents/specialized/market_trade_agent.dart`

- **Capabilities:** Transparent `matchBuyers(...)` scoring commodity, quantity compatibility, and farmer location; reports recorded marketable harvest quantity.
- **Interfaces & Limitations:** `MarketIntelligenceGateway` prepared for Gauri's live mandi price, marketplace, and cold storage repositories. Returns explicit unavailable notices when offline or unconnected; never fabricates buyers or prices and never auto-publishes listings.
