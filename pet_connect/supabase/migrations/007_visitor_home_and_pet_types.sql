-- PetConnect migration 007: browsing without an account, and pet types.
-- Safe to run more than once. Only ADDS columns and read rules; no row is deleted.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
--
-- 1. Businesses say which pets they care for, and which of those they specialise in.
-- 2. Visitors (not signed in) can see approved businesses, their services and free times.
--    They never see phone numbers, emails, owner names or documents.

begin;

-- ---------------------------------------------------------------- 1. pet types

alter table public.providers add column if not exists pet_types      text[] not null default '{}';
alter table public.providers add column if not exists specialist_for text[] not null default '{}';

alter table public.providers drop constraint if exists providers_pet_types_known;
alter table public.providers add constraint providers_pet_types_known
  check (pet_types <@ array['dog', 'cat', 'bird', 'rabbit', 'fish', 'farm', 'exotic']);
alter table public.providers drop constraint if exists providers_specialist_is_served;
alter table public.providers add constraint providers_specialist_is_served
  check (specialist_for <@ pet_types);

-- The sample businesses (no login behind them) get a value so the filters can be tried.
update public.providers set pet_types = array['dog', 'cat']
where user_id is null and pet_types = '{}';

-- ---------------------------------------------------------------- 2. visitors

-- Take back the wide default access first, then allow only the columns the app shows.
revoke all on public.providers, public.services, public.slots from anon;

grant select (id, business_name, category, description, address, lat, lng, rating, review_count, verified,
              accepting_bookings, open_time, close_time, starting_price, photo_url, logo_url, cover_url, gallery,
              pet_types, specialist_for, created_at)
  on public.providers to anon;
grant select on public.services to anon;
grant select (provider_id, date, time, status) on public.slots to anon;

drop policy if exists "visitors read approved providers" on public.providers;
create policy "visitors read approved providers" on public.providers
  for select to anon using (verified = 'verified');

drop policy if exists "visitors read services" on public.services;
create policy "visitors read services" on public.services
  for select to anon
  using (active and exists (select 1 from public.providers p
                            where p.id = services.provider_id and p.verified = 'verified'));

drop policy if exists "visitors read slots" on public.slots;
create policy "visitors read slots" on public.slots
  for select to anon
  using (exists (select 1 from public.providers p
                 where p.id = slots.provider_id and p.verified = 'verified'));

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Pet types added',
   (select count(*) = 2 from information_schema.columns
     where table_schema = 'public' and table_name = 'providers' and column_name in ('pet_types', 'specialist_for'))),
  ('Visitors can browse',
   (select count(*) = 3 from pg_policies where schemaname = 'public' and policyname like 'visitors read%')),
  ('Phone, email and documents hidden',
   not (has_column_privilege('anon', 'public.providers', 'phone', 'select')
        or has_column_privilege('anon', 'public.providers', 'email', 'select')
        or has_column_privilege('anon', 'public.providers', 'owner_name', 'select')
        or has_column_privilege('anon', 'public.providers', 'documents', 'select'))),
  ('Visitors cannot change anything',
   not (has_table_privilege('anon', 'public.providers', 'insert, update, delete')
        or has_table_privilege('anon', 'public.services', 'insert, update, delete')
        or has_table_privilege('anon', 'public.slots', 'insert, update, delete')))
) as checks (rule, ok);
