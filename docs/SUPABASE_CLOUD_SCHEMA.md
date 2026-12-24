# KRISHIVEDA – Supabase PostgreSQL Cloud Schema (Phase 11)

## Migration File
- `supabase/migrations/202612230001_phase11_cloud_schema_and_rls.sql`

## Scope
Only cloud-synchronizable and cross-account tables are exposed to Supabase PostgreSQL. Device-local secrets, raw TFLite model files, and temporary UI state remain exclusively on-device in SQLite.

### Cloud Tables Included
- **Users & Roles:** `users`, `user_roles` (with `verification_status` defaulting to `'unverified'` and guarded by RLS).
- **Digital Farm Profile:** `farms`, `farm_plots`, `crop_records`, `harvest_records`.
- **Operations & Finance:** `farming_tasks`, `expense_records`, `income_records`.
- **Marketplaces:** `produce_listings`, `waste_listings`, `buyer_requirements`, `equipment_listings`, `cold_storage_listings`, `marketplace_requests`.
- **Community:** `community_posts`, `community_comments`.

## Execution Note
Because the Flutter app only uses the Supabase publishable/anon key, DDL migrations must be executed in the **Supabase SQL Editor** by the project owner (`darshan480`).
