# KRISHIVEDA – Farmer Community Module

## Implementation
- SQLite Schema v5 (`lib/core/database/database_constants.dart`, `ecosystem_tables_sql.dart`, `database_migrator.dart`): adds `community_posts` and `community_comments`.
- `lib/features/community/data/community_repository.dart`: `CommunityPost`, `CommunityComment`, `SqliteCommunityRepository`.
- `lib/features/community/presentation/screens/community_screen.dart`: `CommunityScreen` (wired to More -> Community).

## Features
- Create, list, filter by topic (`general`, `crops`, `pest_disease`, `water_soil`, `waste_to_wealth`), comment, report, and soft-delete posts offline-first.
- All mutations enqueue `SyncQueueItem` entries atomically and display a `Local Draft (Pending Cloud Sync)` badge until synchronized with Supabase.
