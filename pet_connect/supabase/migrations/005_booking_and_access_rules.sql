-- PetConnect migration 005: booking, review and access rules.
-- Safe to run more than once. No table, account, booking or review is deleted.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
--
-- What it does:
--   1. Reviews work, and only for the provider that was visited
--   2. One provider, date and time can have only one booking
--   3. Price, service and names on a booking come from the database
--   4. Blocked accounts can no longer read or change app data
--   5. Time slots follow the bookings; only the provider can change them
--   6. Pets are visible only to their owner
--   7. Only provider accounts can register a business
--   8. A pet or service with past bookings can be deleted
--
-- Everything runs in one transaction: if a step fails, nothing is changed.

begin;

-- ---------------------------------------------------------------- 0. check first
-- The new rule allows one booking per time. Stop if the data already breaks it.
do $$
declare dup text;
begin
  select string_agg(code || ' (' || date || ' ' || time || ')', ', ' order by date, time) into dup
  from (
    select code, date, time,
           count(*) over (partition by provider_id, date, time) as n
    from public.bookings
    where status not in ('declined', 'cancelled')
  ) b
  where n > 1;
  if dup is not null then
    raise exception 'Nothing was changed. These bookings share the same time: %. Cancel the extra ones, then run this file again.', dup;
  end if;
end $$;

-- ---------------------------------------------------------------- helpers

-- True when the signed-in account exists and is not blocked.
create or replace function public.is_active() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'active');
$$;
grant execute on function public.is_active() to authenticated;

-- A blocked admin is no longer an admin.
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin' and status = 'active');
$$;

-- "9:00 am" -> "09:00 AM", the one format the app uses.
create or replace function public.clean_time(p_time text) returns text
language plpgsql stable set search_path = public as $$
begin
  return to_char(p_time::time, 'HH12:MI AM');
exception when others then
  raise exception 'Please choose a valid time';
end $$;

-- ---------------------------------------------------------------- 1. reviews

-- A review updates the provider's rating through the update_rating trigger.
-- pg_trigger_depth() > 1 means "called by one of our own triggers", so that
-- update is allowed while a direct change by the provider is still refused.
create or replace function public.guard_providers() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() or pg_trigger_depth() > 1 then return new; end if;
  if tg_op = 'INSERT' then
    if not exists (select 1 from profiles where id = auth.uid() and role = 'provider') then
      raise exception 'Only service provider accounts can register a business';
    end if;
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

drop policy if exists "owner reviews completed booking" on public.reviews;
create policy "owner reviews completed booking" on public.reviews
  for insert to authenticated
  with check (owner_id = auth.uid()
              and exists (select 1 from public.bookings b
                          where b.id = reviews.booking_id
                            and b.provider_id = reviews.provider_id
                            and b.owner_id = auth.uid()
                            and b.status = 'completed'));

-- ---------------------------------------------------------------- 2. one booking per time

-- The database checks this even when two people press Book in the same second.
create unique index if not exists bookings_one_per_time
  on public.bookings (provider_id, date, time)
  where status not in ('declined', 'cancelled');

-- ---------------------------------------------------------------- 3. booking rules

create or replace function public.guard_bookings() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  svc  services%rowtype;
  shop providers%rowtype;
begin
  new.updated_at := now();
  if tg_op = 'INSERT' or new.time is distinct from old.time then
    new.time := clean_time(new.time);
  end if;

  -- SQL editor, admins, and the database clearing a deleted pet or service.
  if auth.uid() is null or is_admin() or pg_trigger_depth() > 1 then return new; end if;

  -- New booking: the phone chooses, the database fills in the facts.
  if tg_op = 'INSERT' then
    select * into shop from providers where id = new.provider_id;
    if shop.id is null or shop.verified <> 'verified' or not shop.accepting_bookings
       or exists (select 1 from profiles where id = shop.user_id and status = 'blocked') then
      raise exception 'This provider is not taking bookings right now';
    end if;

    select * into svc from services
    where id = new.service_id and provider_id = new.provider_id and active;
    if svc.id is null then
      raise exception 'This service is no longer available';
    end if;

    if not exists (select 1 from pets where id = new.pet_id and owner_id = auth.uid()) then
      raise exception 'Please choose one of your own pets';
    end if;

    new.owner_id      := auth.uid();
    new.owner_name    := (select name from profiles where id = auth.uid());
    new.provider_name := shop.business_name;
    new.service_name  := svc.name;
    new.price         := svc.price;
    new.status        := 'pending';
    new.payment       := 'pay_at_salon';
    loop
      new.code := '#PC-' || (floor(random() * 90000) + 10000)::int::text;
      exit when not exists (select 1 from bookings where code = new.code);
    end loop;

  -- Existing booking: only status, date and time can ever change.
  else
    if (new.id, new.code, new.owner_id, new.owner_name, new.provider_id, new.provider_name, new.pet_id, new.pet_name,
        new.service_id, new.service_name, new.price, new.note, new.payment, new.created_at)
       is distinct from
       (old.id, old.code, old.owner_id, old.owner_name, old.provider_id, old.provider_name, old.pet_id, old.pet_name,
        old.service_id, old.service_name, old.price, old.note, old.payment, old.created_at) then
      raise exception 'These booking details cannot be changed';
    end if;

    if old.provider_id = my_provider_id() then
      if (new.date, new.time) is distinct from (old.date, old.time) then
        raise exception 'Providers can only change the booking status';
      end if;
      if new.status <> old.status and (old.status, new.status) not in (
           ('pending', 'accepted'), ('pending', 'declined'),
           ('accepted', 'declined'), ('accepted', 'checked_in'),
           ('checked_in', 'completed')) then
        raise exception 'A % booking cannot be changed to %',
          replace(old.status, '_', ' '), replace(new.status, '_', ' ');
      end if;
      return new;
    end if;

    if old.owner_id <> auth.uid() then
      raise exception 'Not allowed';
    end if;
    if old.status not in ('pending', 'accepted') then
      raise exception 'This booking can no longer be changed';
    end if;
    if new.status not in ('pending', 'cancelled') then
      raise exception 'Owners can only cancel or reschedule';
    end if;
    if new.status = 'cancelled' then
      if (new.date, new.time) is distinct from (old.date, old.time) then
        raise exception 'Owners can only cancel or reschedule';
      end if;
      return new;
    end if;
  end if;

  -- New or rescheduled visit: must be ahead, in Bangladesh time.
  if new.date + new.time::time <= now() at time zone 'Asia/Dhaka' then
    raise exception 'That time has already passed. Please pick another time.';
  end if;
  return new;
end $$;

drop trigger if exists guard_bookings on public.bookings;
create trigger guard_bookings before insert or update on public.bookings
  for each row execute function public.guard_bookings();

-- ---------------------------------------------------------------- 4. blocked accounts

-- "Restrictive" policies are added on top of the normal ones: both must agree.
-- Profiles stay readable so the app can tell the person they are blocked.
do $$
declare t text;
begin
  foreach t in array array['pets','providers','services','slots','bookings','chats','messages','reviews'] loop
    execute format('drop policy if exists "active accounts only" on public.%I', t);
    execute format('create policy "active accounts only" on public.%I as restrictive for all to authenticated '
                   'using ((select public.is_active())) with check ((select public.is_active()))', t);
  end loop;
end $$;

drop policy if exists "active accounts only" on public.profiles;
create policy "active accounts only" on public.profiles as restrictive
  for update to authenticated using ((select public.is_active()));

drop policy if exists "active accounts upload" on storage.objects;
create policy "active accounts upload" on storage.objects as restrictive
  for insert to authenticated with check ((select public.is_active()));

-- The email admins see must stay the one used to sign in.
create or replace function public.guard_profiles() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() then return new; end if;
  if new.status is distinct from old.status then
    raise exception 'Only an admin can change account status';
  end if;
  if new.email is distinct from old.email then
    raise exception 'The account email cannot be changed here';
  end if;
  if new.role is distinct from old.role then
    if old.role is not null or new.role not in ('owner', 'provider') then
      raise exception 'Role can only be chosen once (owner or provider)';
    end if;
  end if;
  return new;
end $$;

-- ---------------------------------------------------------------- 5. time slots

-- The database marks a time as booked or free when a booking changes.
create or replace function public.sync_slot() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op <> 'INSERT' and old.status not in ('declined', 'cancelled') then
    update slots set status = 'available'
    where provider_id = old.provider_id and date = old.date and time = old.time;
  end if;
  if tg_op <> 'DELETE' and new.status not in ('declined', 'cancelled') then
    insert into slots (provider_id, date, time, status)
    values (new.provider_id, new.date, new.time, 'booked')
    on conflict (provider_id, date, time) do update set status = 'booked';
  end if;
  return null;
end $$;

drop trigger if exists sync_slot on public.bookings;
create trigger sync_slot after insert or delete or update of status, date, time on public.bookings
  for each row execute function public.sync_slot();

-- App versions from before this migration still send slot changes for owners.
-- Those are skipped without an error, because sync_slot already did the work.
create or replace function public.guard_slots() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or pg_trigger_depth() > 1 then return new; end if;
  if new.provider_id is distinct from my_provider_id() and not is_admin() then return null; end if;
  new.time := clean_time(new.time);
  -- A provider cannot free a time that has a booking.
  if exists (select 1 from bookings b
             where b.provider_id = new.provider_id and b.date = new.date and b.time = new.time
               and b.status not in ('declined', 'cancelled')) then
    new.status := 'booked';
  end if;
  return new;
end $$;

drop trigger if exists guard_slots on public.slots;
create trigger guard_slots before insert or update on public.slots
  for each row execute function public.guard_slots();

drop policy if exists "provider adds slots" on public.slots;
create policy "provider adds slots" on public.slots
  for insert to authenticated with check (provider_id = my_provider_id() or is_admin());
drop policy if exists "anyone signed in updates slots" on public.slots;
drop policy if exists "provider updates slots" on public.slots;
create policy "provider updates slots" on public.slots
  for update to authenticated using (provider_id = my_provider_id() or is_admin());

-- Repair: free upcoming times that stayed "booked" after a visit was cancelled
-- or moved, and mark times that do have a booking.
update public.slots s set status = 'available'
where s.status = 'booked' and s.date >= current_date
  and not exists (select 1 from public.bookings b
                  where b.provider_id = s.provider_id and b.date = s.date and b.time = s.time
                    and b.status not in ('declined', 'cancelled'));
insert into public.slots (provider_id, date, time, status)
select provider_id, date, time, 'booked' from public.bookings
where date >= current_date and status not in ('declined', 'cancelled')
on conflict (provider_id, date, time) do update set status = 'booked';

-- ---------------------------------------------------------------- 6. pets

-- Providers get the pet's name with the booking, so they do not need this table.
drop policy if exists "read pets" on public.pets;
drop policy if exists "owner reads pets" on public.pets;
create policy "owner reads pets" on public.pets
  for select to authenticated using (owner_id = auth.uid() or is_admin());

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('One booking per time',
   exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'bookings_one_per_time')),
  ('Booking rules active',
   exists (select 1 from pg_trigger where tgname = 'guard_bookings' and tgrelid = 'public.bookings'::regclass and tgtype & 4 = 4)),
  ('Slots follow bookings',
   (select count(*) = 2 from pg_trigger where tgname in ('sync_slot', 'guard_slots'))),
  ('Blocked accounts stopped',
   (select count(*) = 9 from pg_policies where schemaname = 'public' and policyname = 'active accounts only'
      and tablename in ('profiles','pets','providers','services','slots','bookings','chats','messages','reviews'))),
  ('Pets are private',
   (select count(*) = 1 from pg_policies where schemaname = 'public' and tablename = 'pets'
      and cmd in ('SELECT', 'ALL') and permissive = 'PERMISSIVE')),
  ('Only providers change slots',
   (select count(*) = 1 from pg_policies where schemaname = 'public' and tablename = 'slots'
      and cmd in ('UPDATE', 'ALL') and permissive = 'PERMISSIVE')),
  ('Reviews match the visit',
   (select count(*) = 1 from pg_policies where schemaname = 'public' and tablename = 'reviews'
      and cmd in ('INSERT', 'ALL') and permissive = 'PERMISSIVE')),
  ('Security on for every table',
   (select bool_and(relrowsecurity) from pg_class where oid in (
      'public.profiles'::regclass, 'public.pets'::regclass, 'public.providers'::regclass, 'public.services'::regclass,
      'public.slots'::regclass, 'public.bookings'::regclass, 'public.chats'::regclass, 'public.messages'::regclass,
      'public.reviews'::regclass, 'public.account_help_requests'::regclass)))
) as checks (rule, ok);
