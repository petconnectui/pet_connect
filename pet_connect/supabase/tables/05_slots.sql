-- ============================================================
-- PetConnect table 05: slots
-- Time slots on a provider's schedule (open / booked / blocked).
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.slots (
  id           uuid primary key default gen_random_uuid(),
  provider_id  uuid not null references public.providers (id) on delete cascade,
  date         date not null,
  time         text not null,               -- "10:00 AM"
  status       text not null default 'available' check (status in ('available', 'booked')),
  unique (provider_id, date, time)
);

-- 2) Indexes (faster lookups)
create index on public.slots (provider_id, date);

-- 3) Row Level Security: who can read / write
alter table public.slots enable row level security;

create policy "read slots" on public.slots
  for select to authenticated using (true);

create policy "provider adds slots" on public.slots
  for insert to authenticated
  with check (provider_id = my_provider_id() or is_admin() or status = 'booked');

create policy "provider deletes slots" on public.slots
  for delete to authenticated using (provider_id = my_provider_id() or is_admin());

create policy "anyone signed in updates slots" on public.slots
  for update to authenticated using (true);
