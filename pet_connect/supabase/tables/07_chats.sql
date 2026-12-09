-- ============================================================
-- PetConnect table 07: chats
-- One chat between a pet owner and a provider.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
-- ============================================================


-- 1) Table
create table public.chats (
  id             uuid primary key default gen_random_uuid(),
  owner_id       uuid not null references public.profiles (id) on delete cascade,
  provider_id    uuid not null references public.providers (id) on delete cascade,
  owner_name     text not null default '',
  provider_name  text not null default '',
  last_message   text not null default '',
  updated_at     timestamptz not null default now(),
  unique (owner_id, provider_id)
);

-- 2) Row Level Security: who can read / write
alter table public.chats enable row level security;

create policy "members read chats" on public.chats
  for select to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id() or is_admin());

create policy "owner starts chat" on public.chats
  for insert to authenticated
  with check (owner_id = auth.uid() or provider_id = my_provider_id());

create policy "members update chats" on public.chats
  for update to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id());
