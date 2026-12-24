# KRISHIVEDA – Row Level Security (RLS) Design

Every cloud table in `supabase/migrations/202612230001_phase11_cloud_schema_and_rls.sql` has `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` enabled.

## Policy Matrix
1. **Private Farmer Data** (`users`, `farms`, `farm_plots`, `crop_records`, `harvest_records`, `farming_tasks`, `expense_records`, `income_records`):
   - Strictly restricted to `owner_id = auth.uid()` for `SELECT`, `INSERT`, `UPDATE`, and `DELETE`.
2. **Role Assignment Guard** (`user_roles`):
   - Users can manage their own roles (`owner_id = auth.uid()`), but `INSERT`/`UPDATE` enforces `verification_status = 'unverified'` so users cannot self-assign verified/expert/admin status.
3. **Public Marketplace Listings** (`produce_listings`, `waste_listings`, `buyer_requirements`, `equipment_listings`, `cold_storage_listings`):
   - Owners can read/write their own rows (`owner_id = auth.uid()`).
   - Authenticated users can `SELECT` rows where `status = 'published'` AND `is_deleted = FALSE`.
4. **Marketplace Requests** (`marketplace_requests`):
   - Visible and updatable only to the requester (`owner_id = auth.uid()`) or the listing owner (`target_owner_id = auth.uid()`).
5. **Farmer Community** (`community_posts`, `community_comments`):
   - Authenticated users can read non-deleted posts/comments; only `owner_id = auth.uid()` can insert, update, or delete their own posts/comments.
