-- KRISHIVEDA Phase 11 Cloud PostgreSQL Schema & Row Level Security (RLS)
-- Execute in Supabase SQL Editor as project owner/admin.
-- Never run privileged DDL using the client anon key.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Users & Roles
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL,
  phone TEXT,
  preferred_language TEXT NOT NULL DEFAULT 'en',
  primary_role TEXT NOT NULL DEFAULT 'farmer',
  state TEXT,
  district TEXT,
  village_or_city TEXT,
  profile_completed INTEGER NOT NULL DEFAULT 0,
  role_onboarding_completed INTEGER NOT NULL DEFAULT 0,
  sync_status TEXT NOT NULL DEFAULT 'synced',
  last_synced_at TIMESTAMPTZ,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.user_roles (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  role_id TEXT NOT NULL,
  is_primary INTEGER NOT NULL DEFAULT 0,
  badge_label TEXT,
  verification_status TEXT NOT NULL DEFAULT 'unverified' CHECK (verification_status IN ('unverified', 'pending_review', 'verified')),
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Farms, Plots, Crops, Harvests & Tasks (Private Owner-Scoped)
CREATE TABLE IF NOT EXISTS public.farms (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  location_name TEXT NOT NULL,
  district TEXT,
  state TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  total_area DOUBLE PRECISION NOT NULL,
  area_unit TEXT NOT NULL DEFAULT 'acre',
  farming_method TEXT,
  ownership_type TEXT,
  is_archived INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.farm_plots (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID NOT NULL REFERENCES public.farms(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  area DOUBLE PRECISION NOT NULL,
  area_unit TEXT NOT NULL DEFAULT 'acre',
  soil_type TEXT,
  soil_ph DOUBLE PRECISION,
  irrigation_method TEXT,
  is_archived INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.crop_records (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID NOT NULL REFERENCES public.farms(id) ON DELETE CASCADE,
  plot_id UUID NOT NULL REFERENCES public.farm_plots(id) ON DELETE CASCADE,
  crop_name TEXT NOT NULL,
  variety TEXT,
  sowing_date TIMESTAMPTZ NOT NULL,
  expected_harvest_date TIMESTAMPTZ,
  season TEXT NOT NULL DEFAULT 'kharif',
  growth_stage TEXT NOT NULL DEFAULT 'seedling',
  status TEXT NOT NULL DEFAULT 'active',
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.harvest_records (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  crop_record_id UUID NOT NULL REFERENCES public.crop_records(id) ON DELETE CASCADE,
  harvested_at TIMESTAMPTZ NOT NULL,
  quantity_kg DOUBLE PRECISION NOT NULL,
  marketable_quantity DOUBLE PRECISION,
  recoverable_waste_kg DOUBLE PRECISION DEFAULT 0,
  unusable_waste_kg DOUBLE PRECISION DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.farming_tasks (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID NOT NULL REFERENCES public.farms(id) ON DELETE CASCADE,
  plot_id UUID,
  crop_record_id UUID,
  title TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'general',
  priority TEXT NOT NULL DEFAULT 'medium',
  status TEXT NOT NULL DEFAULT 'pending',
  due_at TIMESTAMPTZ NOT NULL,
  is_agent_suggested INTEGER NOT NULL DEFAULT 0,
  is_archived INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Financials (Strict Private Owner-Scoped)
CREATE TABLE IF NOT EXISTS public.expense_records (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID NOT NULL REFERENCES public.farms(id) ON DELETE CASCADE,
  category TEXT NOT NULL,
  description TEXT NOT NULL,
  amount_paise BIGINT NOT NULL,
  incurred_at TIMESTAMPTZ NOT NULL,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.income_records (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID NOT NULL REFERENCES public.farms(id) ON DELETE CASCADE,
  source_type TEXT NOT NULL,
  description TEXT NOT NULL,
  amount_paise BIGINT NOT NULL,
  received_at TIMESTAMPTZ NOT NULL,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Marketplaces (Public read ONLY when explicitly published; owner full access)
CREATE TABLE IF NOT EXISTS public.waste_listings (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID,
  title TEXT,
  waste_type TEXT NOT NULL,
  reuse_pathway TEXT NOT NULL,
  quantity_kg DOUBLE PRECISION NOT NULL,
  contamination_status TEXT NOT NULL DEFAULT 'unknown',
  price_paise BIGINT NOT NULL DEFAULT 0,
  location_name TEXT,
  status TEXT NOT NULL DEFAULT 'draft',
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.produce_listings (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  farm_id UUID,
  crop_name TEXT NOT NULL,
  variety TEXT,
  quantity_kg DOUBLE PRECISION NOT NULL,
  price_per_kg_paise BIGINT NOT NULL,
  location_name TEXT,
  status TEXT NOT NULL DEFAULT 'draft',
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.buyer_requirements (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  commodity_name TEXT NOT NULL,
  quantity_kg DOUBLE PRECISION NOT NULL,
  max_price_per_kg_paise BIGINT,
  location_name TEXT,
  is_waste_requirement INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'open',
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.equipment_listings (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  equipment_name TEXT NOT NULL,
  category TEXT NOT NULL,
  hourly_rate_paise BIGINT NOT NULL,
  location_name TEXT,
  is_available INTEGER NOT NULL DEFAULT 1,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.cold_storage_listings (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  facility_name TEXT NOT NULL,
  available_capacity_tons DOUBLE PRECISION NOT NULL,
  rate_per_quintal_day_paise BIGINT NOT NULL,
  location_name TEXT NOT NULL,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.marketplace_requests (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  listing_type TEXT NOT NULL,
  listing_id UUID NOT NULL,
  requester_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  offered_amount_paise BIGINT,
  quantity_kg DOUBLE PRECISION,
  status TEXT NOT NULL DEFAULT 'pending',
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Farmer Community
CREATE TABLE IF NOT EXISTS public.community_posts (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  author_name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'general',
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  is_reported INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.community_comments (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  post_id UUID NOT NULL REFERENCES public.community_posts(id) ON DELETE CASCADE,
  author_name TEXT NOT NULL,
  body TEXT NOT NULL,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable Row Level Security on ALL cloud tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.farms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.farm_plots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.crop_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.harvest_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.farming_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expense_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.income_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.waste_listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.produce_listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.buyer_requirements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.equipment_listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cold_storage_listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.marketplace_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_comments ENABLE ROW LEVEL SECURITY;

-- Private Owner-Scoped Policies
CREATE POLICY "users_owner_all" ON public.users FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "roles_owner_read" ON public.user_roles FOR SELECT USING (auth.uid() = owner_id);
CREATE POLICY "roles_owner_insert_unverified" ON public.user_roles FOR INSERT WITH CHECK (auth.uid() = owner_id AND verification_status = 'unverified');
CREATE POLICY "roles_owner_update_unverified" ON public.user_roles FOR UPDATE USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id AND verification_status <> 'verified');
CREATE POLICY "farms_owner_all" ON public.farms FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "plots_owner_all" ON public.farm_plots FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "crops_owner_all" ON public.crop_records FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "harvests_owner_all" ON public.harvest_records FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "tasks_owner_all" ON public.farming_tasks FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "expenses_owner_all" ON public.expense_records FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "income_owner_all" ON public.income_records FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);

-- Marketplace Policies (Public read ONLY for published/open non-deleted items)
CREATE POLICY "waste_owner_all" ON public.waste_listings FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "waste_public_published_read" ON public.waste_listings FOR SELECT USING (status = 'published' AND is_deleted = 0);

CREATE POLICY "produce_owner_all" ON public.produce_listings FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "produce_public_published_read" ON public.produce_listings FOR SELECT USING (status = 'published' AND is_deleted = 0);

CREATE POLICY "buyers_owner_all" ON public.buyer_requirements FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "buyers_public_open_read" ON public.buyer_requirements FOR SELECT USING (status = 'open' AND is_deleted = 0);

CREATE POLICY "equipment_owner_all" ON public.equipment_listings FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "equipment_public_read" ON public.equipment_listings FOR SELECT USING (is_available = 1 AND is_deleted = 0);

CREATE POLICY "storage_owner_all" ON public.cold_storage_listings FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "storage_public_read" ON public.cold_storage_listings FOR SELECT USING (is_deleted = 0);

CREATE POLICY "requests_parties_read" ON public.marketplace_requests FOR SELECT USING (auth.uid() = owner_id OR auth.uid() = requester_id);
CREATE POLICY "requests_requester_insert" ON public.marketplace_requests FOR INSERT WITH CHECK (auth.uid() = requester_id);
CREATE POLICY "requests_owner_update" ON public.marketplace_requests FOR UPDATE USING (auth.uid() = owner_id OR auth.uid() = requester_id);

-- Community Policies
CREATE POLICY "community_posts_read" ON public.community_posts FOR SELECT USING (is_deleted = 0);
CREATE POLICY "community_posts_owner_write" ON public.community_posts FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "community_comments_read" ON public.community_comments FOR SELECT USING (is_deleted = 0);
CREATE POLICY "community_comments_owner_write" ON public.community_comments FOR ALL USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);
