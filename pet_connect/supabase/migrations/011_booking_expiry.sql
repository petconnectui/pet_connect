-- PetConnect migration 011: booking requests expire when nobody answers.
-- Safe to run more than once. Only ADDS a status and rules; no row is deleted.
-- Run once in Supabase after 010: SQL Editor -> New query -> paste -> Run.
--
-- Rules:
--   * A request that is still pending at its start time (Bangladesh time) becomes "expired".
--   * The owner and the provider both get a notification.
--   * Supabase Cron checks every minute, so it works while the app is closed.
--   * A provider cannot accept a request after its start time.

begin;

alter table public.bookings drop constraint if exists bookings_status_check;
alter table public.bookings add constraint bookings_status_check
  check (status in ('pending', 'accepted', 'declined', 'checked_in', 'completed', 'cancelled', 'missed', 'expired'));

-- The start of a visit, in Bangladesh time. An old row with an unreadable time counts until the end of its day.
create or replace function public.visit_start(p_date date, p_time text) returns timestamp
language sql stable set search_path = public as $$
  select case when p_time ~* '^\s*(0?[1-9]|1[0-2]):[0-5]\d\s*[ap]m\s*$'
              then p_date + p_time::time else p_date + interval '1 day' end;
$$;

-- Marks unanswered requests as expired and returns how many there were.
create or replace function public.expire_bookings() returns int
language plpgsql security definer set search_path = public as $$
declare
  total int;
begin
  update bookings set status = 'expired'
  where status = 'pending' and visit_start(date, time) <= now() at time zone 'Asia/Dhaka';
  get diagnostics total = row_count;
  return total;
end $$;
revoke all on function public.expire_bookings() from public, anon, authenticated;

create or replace function public.guard_late_accept() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not is_admin()
     and visit_start(old.date, old.time) <= now() at time zone 'Asia/Dhaka' then
    raise exception 'This request has expired because its start time has passed';
  end if;
  return new;
end $$;
revoke all on function public.guard_late_accept() from public, anon, authenticated;

drop trigger if exists guard_late_accept on public.bookings;
create trigger guard_late_accept before update of status on public.bookings
  for each row when (old.status = 'pending' and new.status = 'accepted')
  execute function public.guard_late_accept();

create or replace function public.notify_expired() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  provider_user uuid := (select user_id from providers where id = new.provider_id);
  visit text := new.service_name || ' on ' || to_char(new.date, 'Dy, DD Mon') || ' at ' || new.time;
begin
  perform notify(new.owner_id, 'Booking expired',
    new.provider_name || ' did not answer in time for ' || visit || '. You can book another time.', '/owner/bookings');
  perform notify(provider_user, 'Booking request expired',
    'You did not answer ' || coalesce(nullif(new.owner_name, ''), 'a pet owner') || ' in time for ' || visit || '.',
    '/provider/bookings');
  return null;
end $$;
revoke all on function public.notify_expired() from public, anon, authenticated;

drop trigger if exists notify_expired on public.bookings;
create trigger notify_expired after update of status on public.bookings
  for each row when (old.status <> 'expired' and new.status = 'expired')
  execute function public.notify_expired();

-- ---------------------------------------------------------------- Supabase Cron

do $$
begin
  if to_regnamespace('cron') is null then
    create extension pg_cron;
  end if;
end $$;

-- Scheduling the same name again replaces the old job.
select cron.schedule('expire-bookings', '* * * * *', 'select public.expire_bookings()');
-- Cron writes a log line for every run. Keep one week.
select cron.schedule('clean-cron-log', '30 21 * * *',
  $$delete from cron.job_run_details where end_time < now() - interval '7 days'$$);

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Expired status allowed',
   (select pg_get_constraintdef(oid) like '%expired%' from pg_constraint where conname = 'bookings_status_check')),
  ('Both sides are notified', exists (select 1 from pg_trigger where tgname = 'notify_expired')),
  ('Late accepting is refused', exists (select 1 from pg_trigger where tgname = 'guard_late_accept')),
  ('Cron runs every minute',
   exists (select 1 from cron.job where jobname = 'expire-bookings' and schedule = '* * * * *' and active))
) as checks (rule, ok);
