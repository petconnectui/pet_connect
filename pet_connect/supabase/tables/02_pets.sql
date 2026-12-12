-- ============================================================
-- PetConnect table 02: pets
-- Pets that belong to a pet owner.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.pets (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name        text not null,
  breed       text not null default '',
  age_years   int,
  photo_url   text,
  notes       text,
  created_at  timestamptz not null default now()
);

-- 2) Indexes (faster lookups)
create index on public.pets (owner_id);

-- 3) Row Level Security: who can read / write
alter table public.pets enable row level security;

create policy "read pets" on public.pets
  for select to authenticated using (true);

create policy "owner adds pets" on public.pets
  for insert to authenticated with check (owner_id = auth.uid());

create policy "owner edits pets" on public.pets
  for update to authenticated using (owner_id = auth.uid());

create policy "owner deletes pets" on public.pets
  for delete to authenticated using (owner_id = auth.uid());
