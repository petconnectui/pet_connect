-- PetConnect migration 006: saved notifications for owners, providers and admins.
-- Safe to run more than once. Only ADDS a table, functions and triggers; nothing is deleted.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
--
-- The database writes the notifications itself when a booking or a business changes,
-- so the app only reads them and marks them as read.

begin;

create table if not exists public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles (id) on delete cascade,
  title       text not null,
  body        text not null default '',
  link        text not null default '',
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists notifications_user_created on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

drop policy if exists "read own notifications" on public.notifications;
create policy "read own notifications" on public.notifications
  for select to authenticated using (user_id = auth.uid());
drop policy if exists "update own notifications" on public.notifications;
create policy "update own notifications" on public.notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "active accounts only" on public.notifications;
create policy "active accounts only" on public.notifications as restrictive for all to authenticated
  using ((select public.is_active())) with check ((select public.is_active()));

-- The app may read its notifications and change is_read, nothing else.
revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (is_read) on public.notifications to authenticated;

create or replace function public.notify(p_user uuid, p_title text, p_body text, p_link text) returns void
language sql security definer set search_path = public as $$
  insert into notifications (user_id, title, body, link)
  select p_user, p_title, p_body, p_link where p_user is not null;
$$;
revoke all on function public.notify(uuid, text, text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------- bookings

create or replace function public.notify_booking() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  provider_user uuid := (select user_id from providers where id = new.provider_id);
  visit text := new.service_name || ' on ' || to_char(new.date, 'Dy, DD Mon') || ' at ' || new.time;
  pet text := coalesce(nullif(new.pet_name, ''), 'your pet');
begin
  if tg_op = 'INSERT' then
    perform notify(provider_user, 'New booking request',
      coalesce(nullif(new.owner_name, ''), 'A pet owner') || ' booked ' || visit || '.', '/provider/bookings');
    return null;
  end if;

  if new.status is distinct from old.status then
    case new.status
      when 'accepted' then
        perform notify(new.owner_id, 'Booking confirmed', new.provider_name || ' confirmed ' || visit || '.', '/owner/bookings');
      when 'declined' then
        perform notify(new.owner_id, 'Booking declined', new.provider_name || ' cannot take ' || visit || '.', '/owner/bookings');
      when 'checked_in' then
        perform notify(new.owner_id, 'Checked in', initcap(pet) || ' is checked in at ' || new.provider_name || '.', '/owner/bookings');
      when 'completed' then
        perform notify(new.owner_id, 'Visit completed', 'How was ' || new.provider_name || '? You can leave a review.', '/owner/bookings');
      when 'cancelled' then
        perform notify(provider_user, 'Booking cancelled', new.owner_name || ' cancelled ' || visit || '.', '/provider/bookings');
      when 'pending' then
        if (new.date, new.time) is distinct from (old.date, old.time) then
          perform notify(provider_user, 'Booking rescheduled', new.owner_name || ' moved their booking to ' || visit || '.', '/provider/bookings');
        end if;
      else null;
    end case;
  end if;
  return null;
end $$;

drop trigger if exists notify_booking on public.bookings;
create trigger notify_booking after insert or update of status, date, time on public.bookings
  for each row execute function public.notify_booking();

-- ---------------------------------------------------------------- businesses

create or replace function public.notify_provider() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    if new.verified = 'pending' then
      insert into notifications (user_id, title, body, link)
      select id, 'New provider to review', new.business_name || ' is waiting for approval.', '/admin/verify/' || new.id
      from profiles where role = 'admin' and status = 'active';
    end if;
  elsif new.verified is not distinct from old.verified then
    return null;
  elsif new.verified = 'verified' then
    perform notify(new.user_id, 'Business approved', new.business_name || ' is now visible to pet owners.', '/provider/dashboard');
  elsif new.verified = 'suspended' then
    perform notify(new.user_id, 'Business suspended', new.business_name || ' is hidden from pet owners for now.', '/provider/dashboard');
  end if;
  return null;
end $$;

drop trigger if exists notify_provider on public.providers;
create trigger notify_provider after insert or update of verified on public.providers
  for each row execute function public.notify_provider();

do $$
begin
  alter publication supabase_realtime add table public.notifications;
exception when duplicate_object then null;
end $$;

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Notifications table', to_regclass('public.notifications') is not null),
  ('Only own notifications',
   (select count(*) = 3 from pg_policies where schemaname = 'public' and tablename = 'notifications')),
  ('Created by the database',
   (select count(*) = 2 from pg_trigger where tgname in ('notify_booking', 'notify_provider'))),
  ('Live updates',
   exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'notifications'))
) as checks (rule, ok);
