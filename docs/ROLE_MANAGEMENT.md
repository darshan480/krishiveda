# KRISHIVEDA — Multi-Role Management & Profiles (Phase 3B)

## 1. Supported Ecosystem Roles (7 Roles)

A single KRISHIVEDA user account can hold multiple roles simultaneously without creating separate accounts:

| Role | ID | Initial Priority | Role-Specific Profile Fields |
| :--- | :--- | :---: | :--- |
| **Farmer** | `farmer` | Yes | Experience (years), primary crops, approx. land area & unit, farming method |
| **Farm Worker** | `farm_worker` | Yes | Skills, experience (years), availability, expected daily wages (INR paise), preferred location |
| **Buyer** | `buyer` | Yes | Buyer/business name, required agricultural products, preferred location, approx. purchase quantity, waste-to-wealth interest |
| **Seller / Supplier** | `seller_supplier` | Secondary | Business/store name, product categories, service locations |
| **Equipment Provider** | `equipment_provider` | Secondary | Equipment categories, rental availability, service locations |
| **Cold Storage Provider** | `cold_storage_provider` | Secondary | Facility name, approx. storage capacity (tons), supported commodities, facility location |
| **Agricultural Expert** | `agricultural_expert` | Secondary | Specialization, qualifications, experience (years), preferred consultation languages |

## 2. Verification Status & Permissions

- Every self-declared role assignment in `user_roles` defaults to `verification_status = 'unverified'` (`RoleVerificationStatus.unverified`).
- Selecting a role such as **Agricultural Expert** or **Cold Storage Provider** never auto-grants privileged access or verified expert badges; verification is reserved for future administrative/expert workflows.
- All profile and role queries strictly enforce `owner_id = activeUserId` so users can never view or modify another user's records.

## 3. Active Role & Role Switching

- Users must retain at least one assigned role (`removeRole` rejects removing the last remaining role).
- Users can add roles, remove non-last roles, and switch their active role from **Manage Roles** or **Settings**.
- Switching the active role updates both `users.primary_role` (`user_roles.is_primary`) and `user_preferences.active_role_id`.

## 4. Common Profile & Photo Storage

- Common fields stored on `users`: `full_name`, `phone` (optional), `email`, `photo_path`, `state`, `district`, `village_or_city`, `preferred_language`, `profile_completed`, `role_onboarding_completed`.
- Profile photographs picked via `image_picker` are copied into application-controlled storage (`<appDocuments>/profile_photos/`) via [LocalProfilePhotoStorage](file:///d:/KRISHIVEDA/lib/core/services/profile_photo_storage.dart) so they remain available offline.

## 5. Offline Behavior & Sync Queue

- Previously authenticated users can view/edit local common and role-specific profiles, view/switch/manage roles, and update preferences (`en`, `hi`, `mr` preview; `light`, `dark`, `system` theme; notification/voice toggles) offline.
- Every local mutation is recorded atomically in `sync_queue_items` for future Supabase synchronization (not yet enabled in Phase 3B).
