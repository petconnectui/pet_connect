-- ============================================================
-- PetConnect table 06: bookings
-- A pet owner's booking of a service at a time slot.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.bookings (
  id            uuid primary key default gen_random_uuid(),
  code          text not null unique
                  default ('#PC-' || (floor(random() * 90000) + 10000)::int::text),
  owner_id      uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  owner_name    text not null default '',
  provider_id   uuid not null references public.providers (id) on delete cascade,
  provider_name text not null default '',
  pet_id        uuid references public.pets (id) on delete set null,
  pet_name      text not null default '',
  service_id    uuid references public.services (id) on delete set null,
  service_name  text not null default '',
  price         int not null default 0,
  date          date not null,
  time          text not null,
  note          text not null default '',
  status        text not null default 'pending'
                  check (status in ('pending', 'accepted', 'declined', 'checked_in', 'completed', 'cancelled')),
  payment       text not null default 'pay_at_salon',
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- 2) Indexes (faster lookups)
create index on public.bookings (owner_id);
create index on public.bookings (provider_id);

-- 3) Functions and triggers for this table
create or replace function public.guard_bookings() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_at := now();
  if auth.uid() is null or is_admin() then return new; end if;

  if old.provider_id = my_provider_id() then
    if (new.owner_id, new.provider_id, new.pet_id, new.service_id, new.price, new.date, new.time, new.code)
       is distinct from
       (old.owner_id, old.provider_id, old.pet_id, old.service_id, old.price, old.date, old.time, old.code) then
      raise exception 'Providers can only change the booking status';
    end if;
    return new;
  end if;

  if old.owner_id = auth.uid() then
    if new.status not in ('pending', 'cancelled') then
      raise exception 'Owners can only cancel or reschedule';
    end if;
    if (new.owner_id, new.provider_id, new.pet_id, new.service_id, new.price, new.code)
       is distinct from
       (old.owner_id, old.provider_id, old.pet_id, old.service_id, old.price, old.code) then
      raise exception 'Owners can only change date, time or cancel';
    end if;
    return new;
  end if;

  raise exception 'Not allowed';
end $$;

create trigger guard_bookings before update on public.bookings
  for each row execute function public.guard_bookings();

-- 4) Row Level Security: who can read / write
alter table public.bookings enable row level security;

create policy "read own bookings" on public.bookings
  for select to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id() or is_admin());

create policy "owner creates booking" on public.bookings
  for insert to authenticated with check (owner_id = auth.uid() and status = 'pending');

create policy "parties update booking" on public.bookings
  for update to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id() or is_admin());

create policy "admin deletes bookings" on public.bookings
  for delete to authenticated using (is_admin());
