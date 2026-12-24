# Buyer-Seller Matching (Phase 9)

- **Location:** `MarketTradeAgent.matchBuyers(...)` (`lib/agents/specialized/market_trade_agent.dart`) + `SqliteMarketplaceRepository.listOpenBuyerRequirements(...)`.
- **Matching Criteria:** Commodity compatibility, quantity compatibility, and farmer location sorting.
- **Limitation:** Operates on local SQLite records without fabricating buyers; cross-account public matching activates in Phase 11 cloud sync.
