-- ============================================================
-- PetConnect table 04: services
-- Services a provider offers (name, price, duration).
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
-- ============================================================


-- 1) Table
create table public.services (
  id            uuid primary key default gen_random_uuid(),
  provider_id   uuid not null references public.providers (id) on delete cascade,
  name          text not null,
  price         int not null,
  duration_min  int not null default 30,
  active        boolean not null default true,
  popular       boolean not null default false,
  created_at    timestamptz not null default now()
);

-- 2) Indexes (faster lookups)
create index on public.services (provider_id);

-- 3) Row Level Security: who can read / write
alter table public.services enable row level security;

create policy "read services" on public.services
  for select to authenticated using (true);

create policy "provider manages services" on public.services
  for all to authenticated
  using (provider_id = my_provider_id() or is_admin())
  with check (provider_id = my_provider_id() or is_admin());
