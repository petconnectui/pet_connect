-- ============================================================
-- PetConnect table 03: providers
-- Service provider businesses: details, location, hours, documents, verification.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.providers (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid unique references public.profiles (id) on delete cascade,
  business_name      text not null,
  owner_name         text not null default '',
  category           text not null default 'grooming'
                       check (category in ('grooming', 'vet', 'sitting', 'daycare')),
  description        text not null default '',
  address            text not null default '',
  phone              text not null default '',
  email              text not null default '',
  lat                double precision not null default 0,
  lng                double precision not null default 0,
  rating             numeric(2,1) not null default 0,
  review_count       int not null default 0,
  verified           text not null default 'pending'
                       check (verified in ('pending', 'verified', 'suspended')),
  accepting_bookings boolean not null default true,
  open_time          text not null default '9:00 AM',
  close_time         text not null default '7:00 PM',
  starting_price     int not null default 0,
  photo_url          text,
  logo_url           text,                  -- round business logo
  cover_url          text,                  -- wide banner on the business page
  gallery            text[] not null default '{}', -- extra photos
  documents          jsonb not null default '{}'::jsonb, -- {"nid": path, "trade_license": path, "tin": path}
  created_at         timestamptz not null default now()
);

-- 2) Added later (supabase/migrations)
alter table public.providers add column if not exists logo_url  text;

alter table public.providers add column if not exists cover_url text;

alter table public.providers add column if not exists gallery   text[] not null default '{}';

-- 3) Functions and triggers for this table
create or replace function public.my_provider_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from providers where user_id = auth.uid();
$$;

create or replace function public.guard_providers() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() then return new; end if;
  if tg_op = 'INSERT' then
    new.verified := 'pending';
    new.user_id := auth.uid();
    new.rating := 0;
    new.review_count := 0;
  elsif new.verified is distinct from old.verified
        or new.user_id is distinct from old.user_id
        or new.rating is distinct from old.rating
        or new.review_count is distinct from old.review_count then
    raise exception 'Providers cannot change verification, owner or rating';
  end if;
  return new;
end $$;

create trigger guard_providers before insert or update on public.providers
  for each row execute function public.guard_providers();

-- 4) Row Level Security: who can read / write
alter table public.providers enable row level security;

create policy "read verified, own or admin" on public.providers
  for select to authenticated
  using (verified = 'verified' or user_id = auth.uid() or is_admin());

create policy "provider registers" on public.providers
  for insert to authenticated with check (user_id = auth.uid() or is_admin());

create policy "provider edits own or admin" on public.providers
  for update to authenticated using (user_id = auth.uid() or is_admin());

create policy "admin deletes providers" on public.providers
  for delete to authenticated using (is_admin());
