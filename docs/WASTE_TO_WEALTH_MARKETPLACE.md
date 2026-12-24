# Waste-to-Wealth Marketplace (Phase 9)

- **Location:** `lib/features/marketplace/presentation/screens/waste_marketplace_screen.dart`, `SqliteMarketplaceRepository`
- **Capabilities:** Create, view, edit, search, filter (category & status), and archive `WasteListing`s stored in SQLite `waste_listings` (v4).
- **Lifecycle:** `draft`, `pending_sync`, `published` (cloud-confirmed only), `reserved`, `completed`, `archived`.
- **Safety:** Tracks `contamination_status` (`clean`, `unknown`, `contaminated`); `ResourceSustainabilityAgent` blocks contaminated waste from unsafe food/feed/raw reuse.
