-- ============================================================
-- PetConnect table 01: profiles
-- Every user: name, email, phone, photo, role (owner / provider / admin) and status.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  name        text not null default '',
  email       text not null default '',
  phone       text not null default '',
  photo_url   text,
  cover_url   text,                         -- profile banner
  role        text check (role in ('owner', 'provider', 'admin')),
  status      text not null default 'active' check (status in ('active', 'blocked')),
  created_at  timestamptz not null default now()
);

-- 2) Added later (supabase/migrations)
alter table public.profiles  add column if not exists cover_url text;

create or replace function public.login_portal(p_portal text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  r text;
  s text;
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  if p_portal not in ('owner', 'provider') then
    raise exception 'Unknown login type';
  end if;

  select role, status into r, s from public.profiles where id = auth.uid();

  if s = 'blocked' then
    return 'blocked';
  end if;

  -- New account that has not chosen yet: the login form it used decides (one time only).
  if r is null then
    update public.profiles set role = p_portal where id = auth.uid() and role is null;
    return 'ok';
  end if;

  if r = p_portal then
    return 'ok';
  end if;
  return 'wrong:' || r;
end $$;

-- 3) Functions and triggers for this table
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, name, phone, photo_url)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    new.raw_user_meta_data ->> 'avatar_url'
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.guard_profiles() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() then return new; end if;
  if new.status is distinct from old.status then
    raise exception 'Only an admin can change account status';
  end if;
  if new.role is distinct from old.role then
    if old.role is not null or new.role not in ('owner', 'provider') then
      raise exception 'Role can only be chosen once (owner or provider)';
    end if;
  end if;
  return new;
end $$;

create trigger guard_profiles before update on public.profiles
  for each row execute function public.guard_profiles();

-- 4) Row Level Security: who can read / write
alter table public.profiles enable row level security;

create policy "read own profile or admin" on public.profiles
  for select to authenticated using (id = auth.uid() or is_admin());

create policy "update own profile or admin" on public.profiles
  for update to authenticated using (id = auth.uid() or is_admin());
