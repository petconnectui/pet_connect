-- PetConnect migration 008: visit length, running late and missed visits.
-- Safe to run more than once. Only ADDS columns and rules; no row is deleted.
-- Run once in Supabase after 007: SQL Editor -> New query -> paste -> Run.
--
-- Rules:
--   * A customer may arrive up to 15 minutes late. After that the business may mark the visit as missed.
--   * 2 missed visits in 90 days: new bookings ask the customer to confirm that they are coming.
--   * 3 missed visits in 90 days: no new bookings until 7 days after the last missed visit.
--   * A visit marked as missed by mistake can still be checked in on the same day. Cancelling is never "missed".

begin;

alter table public.bookings add column if not exists duration_min       int not null default 30;
alter table public.bookings add column if not exists late_minutes       int;
alter table public.bookings add column if not exists owner_confirmed_at timestamptz;
alter table public.bookings add column if not exists needs_confirmation boolean not null default false;

alter table public.bookings drop constraint if exists bookings_status_check;
alter table public.bookings add constraint bookings_status_check
  check (status in ('pending', 'accepted', 'declined', 'checked_in', 'completed', 'cancelled', 'missed'));
alter table public.bookings drop constraint if exists bookings_late_minutes_check;
alter table public.bookings add constraint bookings_late_minutes_check check (late_minutes in (0, 5, 10, 15));

-- Two more kinds of service.
alter table public.providers drop constraint if exists providers_category_check;
alter table public.providers add constraint providers_category_check
  check (category in ('grooming', 'vet', 'sitting', 'daycare', 'walking', 'training'));

create or replace function public.missed_visits(p_owner uuid) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from bookings
  where owner_id = p_owner and status = 'missed' and date > (now() at time zone 'Asia/Dhaka')::date - 90;
$$;
revoke all on function public.missed_visits(uuid) from public, anon, authenticated;

create or replace function public.guard_bookings() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  svc       services%rowtype;
  shop      providers%rowtype;
  local_now timestamp := now() at time zone 'Asia/Dhaka';
  missed    int;
  resume_on date;
begin
  new.updated_at := now();
  if tg_op = 'INSERT' or new.time is distinct from old.time then
    new.time := clean_time(new.time);
  end if;

  -- SQL editor, admins, and the database clearing a deleted pet or service.
  if auth.uid() is null or is_admin() or pg_trigger_depth() > 1 then return new; end if;

  -- New booking: the phone chooses, the database fills in the facts.
  if tg_op = 'INSERT' then
    missed := missed_visits(auth.uid());
    if missed >= 3 then
      select max(date) + 7 into resume_on from bookings where owner_id = auth.uid() and status = 'missed';
      if local_now::date < resume_on then
        raise exception 'Booking is paused until % because of % missed visits.', to_char(resume_on, 'FMDD Mon'), missed;
      end if;
    end if;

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

    new.owner_id           := auth.uid();
    new.owner_name         := (select name from profiles where id = auth.uid());
    new.provider_name      := shop.business_name;
    new.service_name       := svc.name;
    new.price              := svc.price;
    new.duration_min       := svc.duration_min;
    new.status             := 'pending';
    new.payment            := 'pay_at_salon';
    new.late_minutes       := null;
    new.owner_confirmed_at := null;
    new.needs_confirmation := missed >= 2;
    loop
      new.code := '#PC-' || (floor(random() * 90000) + 10000)::int::text;
      exit when not exists (select 1 from bookings where code = new.code);
    end loop;

  -- Existing booking: only status, date, time and the customer's answer can ever change.
  else
    if (new.id, new.code, new.owner_id, new.owner_name, new.provider_id, new.provider_name, new.pet_id, new.pet_name,
        new.service_id, new.service_name, new.price, new.note, new.payment, new.created_at, new.duration_min,
        new.needs_confirmation)
       is distinct from
       (old.id, old.code, old.owner_id, old.owner_name, old.provider_id, old.provider_name, old.pet_id, old.pet_name,
        old.service_id, old.service_name, old.price, old.note, old.payment, old.created_at, old.duration_min,
        old.needs_confirmation) then
      raise exception 'These booking details cannot be changed';
    end if;

    if old.provider_id = my_provider_id() then
      if (new.date, new.time) is distinct from (old.date, old.time) then
        raise exception 'Providers can only change the booking status';
      end if;
      if (new.late_minutes, new.owner_confirmed_at) is distinct from (old.late_minutes, old.owner_confirmed_at) then
        raise exception 'Only the customer can answer this';
      end if;
      if new.status <> old.status and (old.status, new.status) not in (
           ('pending', 'accepted'), ('pending', 'declined'),
           ('accepted', 'declined'), ('accepted', 'checked_in'), ('accepted', 'missed'),
           ('missed', 'checked_in'), ('checked_in', 'completed')) then
        raise exception 'A % booking cannot be changed to %',
          replace(old.status, '_', ' '), replace(new.status, '_', ' ');
      end if;
      if new.status = 'missed' and old.status <> 'missed'
         and local_now < old.date + old.time::time + interval '15 minutes' then
        raise exception 'You can mark a visit as missed 15 minutes after its start time';
      end if;
      if old.status = 'missed' and new.status = 'checked_in' and old.date <> local_now::date then
        raise exception 'A missed visit can only be corrected on the same day';
      end if;
      return new;
    end if;

    if old.owner_id <> auth.uid() then
      raise exception 'Not allowed';
    end if;
    if old.status not in ('pending', 'accepted') then
      raise exception 'This booking can no longer be changed';
    end if;

    -- "I am coming" (0) or "I will be 5, 10 or 15 minutes late".
    if (new.status, new.date, new.time) is not distinct from (old.status, old.date, old.time)
       and new.late_minutes is not null then
      if old.status <> 'accepted' then
        raise exception 'The provider has not confirmed this booking yet';
      end if;
      if local_now > old.date + old.time::time + interval '15 minutes' then
        raise exception 'The 15 minute limit for this visit has passed. Please message the provider.';
      end if;
      new.owner_confirmed_at := now();
      return new;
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
    new.late_minutes := null;
    new.owner_confirmed_at := null;
  end if;

  -- New or rescheduled visit: must be ahead, in Bangladesh time.
  if new.date + new.time::time <= local_now then
    raise exception 'That time has already passed. Please pick another time.';
  end if;
  return new;
end $$;

-- ---------------------------------------------------------------- notifications

create or replace function public.notify_visit() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  provider_user uuid := (select user_id from providers where id = new.provider_id);
  missed int;
begin
  if new.status = 'missed' and old.status <> 'missed' then
    missed := missed_visits(new.owner_id);
    perform notify(new.owner_id, 'Visit missed',
      new.service_name || ' at ' || new.provider_name || ' was marked as missed. ' ||
      case when missed >= 3 then 'New bookings are paused for 7 days.'
           when missed = 2 then 'From now on, please confirm each visit.'
           else 'Next time, cancel or tell them you are late.' end, '/owner/record');
  elsif new.late_minutes is distinct from old.late_minutes and new.late_minutes > 0 then
    perform notify(provider_user, 'Customer running late',
      new.owner_name || ' will be ' || new.late_minutes || ' minutes late for ' || new.service_name ||
      ' at ' || new.time || '.', '/provider/bookings');
  end if;
  return null;
end $$;
revoke all on function public.notify_visit() from public, anon, authenticated;

drop trigger if exists notify_visit on public.bookings;
create trigger notify_visit after update of status, late_minutes on public.bookings
  for each row execute function public.notify_visit();

-- Existing bookings get the length of their service. Guards are for the app, so the SQL editor may do this.
update public.bookings b set duration_min = s.duration_min
from public.services s
where s.id = b.service_id and b.duration_min = 30 and s.duration_min <> 30;

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Visit columns added',
   (select count(*) = 4 from information_schema.columns where table_schema = 'public' and table_name = 'bookings'
     and column_name in ('duration_min', 'late_minutes', 'owner_confirmed_at', 'needs_confirmation'))),
  ('Missed status allowed',
   (select pg_get_constraintdef(oid) like '%missed%' from pg_constraint where conname = 'bookings_status_check')),
  ('Late and missed notifications', exists (select 1 from pg_trigger where tgname = 'notify_visit')),
  ('Walking and training added',
   (select pg_get_constraintdef(oid) like '%training%' from pg_constraint where conname = 'providers_category_check'))
) as checks (rule, ok);
