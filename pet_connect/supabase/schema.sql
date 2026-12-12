-- =====================================================================
-- PetConnect - Supabase schema
-- Run once in Supabase dashboard > SQL Editor > New query > Run.
-- Safe to re-run: it drops and recreates the app tables (data is lost).
-- =====================================================================

-- ---------------------------------------------------------------- reset
drop table if exists public.reviews  cascade;
drop table if exists public.messages cascade;
drop table if exists public.chats    cascade;
drop table if exists public.bookings cascade;
drop table if exists public.slots    cascade;
drop table if exists public.services cascade;
drop table if exists public.providers cascade;
drop table if exists public.pets     cascade;
drop table if exists public.profiles cascade;

-- ---------------------------------------------------------------- tables

-- One row per login (auth.users). Created automatically by a trigger.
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

create table public.pets (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name        text not null,
  breed       text not null default '',
  age_years   int,
  photo_url   text,
  notes       text,
  created_at  timestamptz not null default now()
);

-- A business. user_id is the provider's login (null for demo providers).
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

create table public.slots (
  id           uuid primary key default gen_random_uuid(),
  provider_id  uuid not null references public.providers (id) on delete cascade,
  date         date not null,
  time         text not null,               -- "10:00 AM"
  status       text not null default 'available' check (status in ('available', 'booked')),
  unique (provider_id, date, time)
);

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

create table public.messages (
  id         uuid primary key default gen_random_uuid(),
  chat_id    uuid not null references public.chats (id) on delete cascade,
  sender_id  uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  text       text not null,
  sent_at    timestamptz not null default now()
);

create table public.reviews (
  id           uuid primary key default gen_random_uuid(),
  booking_id   uuid unique references public.bookings (id) on delete cascade,
  owner_id     uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  provider_id  uuid not null references public.providers (id) on delete cascade,
  stars        int not null check (stars between 1 and 5),
  text         text not null default '',
  created_at   timestamptz not null default now()
);

create index on public.pets (owner_id);
create index on public.services (provider_id);
create index on public.slots (provider_id, date);
create index on public.bookings (owner_id);
create index on public.bookings (provider_id);
create index on public.messages (chat_id, sent_at);

-- ---------------------------------------------------------------- helpers

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

-- The provider row that belongs to the logged-in user (null if none).
create or replace function public.my_provider_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from providers where user_id = auth.uid();
$$;

-- New login -> profile row. Register passes name and phone as metadata.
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

-- ---------------------------------------------------------------- guards
-- auth.uid() is null in the SQL editor, so these let you edit anything there.

-- Users can't change their own status, and can set their role once
-- (owner or provider only). Admins are made in the SQL editor.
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

-- Providers can't verify themselves.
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

-- Provider: change status only. Owner: cancel, or reschedule (back to pending).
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

-- Keep the chat list's last message up to date.
create or replace function public.touch_chat() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update chats set last_message = new.text, updated_at = now() where id = new.chat_id;
  return new;
end $$;

create trigger touch_chat after insert on public.messages
  for each row execute function public.touch_chat();

-- Recalculate a provider's rating when a review is added.
create or replace function public.update_rating() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update providers p set
    rating = coalesce((select round(avg(stars)::numeric, 1) from reviews where provider_id = p.id), 0),
    review_count = (select count(*) from reviews where provider_id = p.id)
  where p.id = new.provider_id;
  return new;
end $$;

create trigger update_rating after insert on public.reviews
  for each row execute function public.update_rating();

-- ---------------------------------------------------------------- row level security

alter table public.profiles  enable row level security;
alter table public.pets      enable row level security;
alter table public.providers enable row level security;
alter table public.services  enable row level security;
alter table public.slots     enable row level security;
alter table public.bookings  enable row level security;
alter table public.chats     enable row level security;
alter table public.messages  enable row level security;
alter table public.reviews   enable row level security;

-- profiles
create policy "read own profile or admin" on public.profiles
  for select to authenticated using (id = auth.uid() or is_admin());
create policy "update own profile or admin" on public.profiles
  for update to authenticated using (id = auth.uid() or is_admin());

-- pets (providers see pet names on bookings, so any signed-in user can read)
create policy "read pets" on public.pets
  for select to authenticated using (true);
create policy "owner adds pets" on public.pets
  for insert to authenticated with check (owner_id = auth.uid());
create policy "owner edits pets" on public.pets
  for update to authenticated using (owner_id = auth.uid());
create policy "owner deletes pets" on public.pets
  for delete to authenticated using (owner_id = auth.uid());

-- providers (owners only see verified ones)
create policy "read verified, own or admin" on public.providers
  for select to authenticated
  using (verified = 'verified' or user_id = auth.uid() or is_admin());
create policy "provider registers" on public.providers
  for insert to authenticated with check (user_id = auth.uid() or is_admin());
create policy "provider edits own or admin" on public.providers
  for update to authenticated using (user_id = auth.uid() or is_admin());
create policy "admin deletes providers" on public.providers
  for delete to authenticated using (is_admin());

-- services
create policy "read services" on public.services
  for select to authenticated using (true);
create policy "provider manages services" on public.services
  for all to authenticated
  using (provider_id = my_provider_id() or is_admin())
  with check (provider_id = my_provider_id() or is_admin());

-- slots (owners mark a slot booked when they book)
create policy "read slots" on public.slots
  for select to authenticated using (true);
-- Providers add any slot; owners can only add a slot as 'booked' when they book.
create policy "provider adds slots" on public.slots
  for insert to authenticated
  with check (provider_id = my_provider_id() or is_admin() or status = 'booked');
create policy "provider deletes slots" on public.slots
  for delete to authenticated using (provider_id = my_provider_id() or is_admin());
create policy "anyone signed in updates slots" on public.slots
  for update to authenticated using (true);

-- bookings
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

-- chats and messages
create policy "members read chats" on public.chats
  for select to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id() or is_admin());
create policy "owner starts chat" on public.chats
  for insert to authenticated
  with check (owner_id = auth.uid() or provider_id = my_provider_id());
create policy "members update chats" on public.chats
  for update to authenticated
  using (owner_id = auth.uid() or provider_id = my_provider_id());

create policy "members read messages" on public.messages
  for select to authenticated
  using (exists (select 1 from chats c where c.id = chat_id
                 and (c.owner_id = auth.uid() or c.provider_id = my_provider_id())));
create policy "members send messages" on public.messages
  for insert to authenticated
  with check (sender_id = auth.uid()
              and exists (select 1 from chats c where c.id = chat_id
                          and (c.owner_id = auth.uid() or c.provider_id = my_provider_id())));

-- reviews
create policy "read reviews" on public.reviews
  for select to authenticated using (true);
create policy "owner reviews completed booking" on public.reviews
  for insert to authenticated
  with check (owner_id = auth.uid()
              and exists (select 1 from bookings b where b.id = booking_id
                          and b.owner_id = auth.uid() and b.status = 'completed'));

-- ---------------------------------------------------------------- API access
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant execute on function public.is_admin(), public.my_provider_id() to authenticated;

-- ---------------------------------------------------------------- realtime
-- Lets the app's .stream() calls update live.
do $$
declare t text;
begin
  foreach t in array array['profiles','pets','providers','services','slots','bookings','chats','messages','reviews'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------- storage
-- media: public photos (profile, pet, business). documents: private provider documents.
insert into storage.buckets (id, name, public)
values ('media', 'media', true), ('documents', 'documents', false)
on conflict (id) do nothing;

drop policy if exists "upload own media" on storage.objects;
drop policy if exists "update own media" on storage.objects;
drop policy if exists "upload own documents" on storage.objects;
drop policy if exists "read own documents or admin" on storage.objects;

-- Files go in a folder named after the user's id: {uid}/...
create policy "upload own media" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "update own media" on storage.objects
  for update to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "upload own documents" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'documents' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "read own documents or admin" on storage.objects
  for select to authenticated
  using (bucket_id = 'documents' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- ---------------------------------------------------------------- demo data
-- Six verified demo providers so the owner app has something to show.
-- Happy Paws Grooming has a fixed id used by the app's test buttons.
insert into public.providers
  (id, business_name, owner_name, category, description, address, phone, email,
   lat, lng, rating, review_count, verified, starting_price)
values
  ('00000000-0000-0000-0000-000000000001', 'Happy Paws Grooming', 'Tanvir Ahmed', 'grooming',
   'Full grooming, bathing & spa', 'House 42, Road 11, Banani, Dhaka', '+880 1712-987654',
   'contact@happypaws.com', 23.7937, 90.4066, 4.8, 124, 'verified', 400),
  ('00000000-0000-0000-0000-000000000002', 'PetCare Studio', 'Nadia Islam', 'grooming',
   'Grooming, boarding & training', 'Road 27, Dhanmondi, Dhaka', '+880 1811-223344',
   'hello@petcarestudio.com', 23.7465, 90.3760, 4.8, 98, 'verified', 280),
  ('00000000-0000-0000-0000-000000000003', 'Paws & Claws Vet', 'Dr. Elena Rostova', 'vet',
   'General practice, vaccines', 'Gulshan 2, Dhaka', '+880 1915-556677',
   'clinic@pawsclaws.com', 23.7925, 90.4151, 4.8, 210, 'verified', 500),
  ('00000000-0000-0000-0000-000000000004', 'Happy Tails Daycare', 'Farhan Kabir', 'daycare',
   'Daycare & spa', 'Sector 7, Uttara, Dhaka', '+880 1622-112233',
   'hi@happytails.com', 23.8697, 90.3990, 4.6, 57, 'verified', 600),
  ('00000000-0000-0000-0000-000000000005', 'Pawsitive Walkers', 'Rahim Chowdhury', 'sitting',
   'Dog walking & pet sitting', 'Dhanmondi 8A, Dhaka', '+880 1533-445566',
   'walk@pawsitive.com', 23.7490, 90.3720, 4.5, 33, 'verified', 350),
  ('00000000-0000-0000-0000-000000000006', 'Dr. Rafiq Pet Clinic', 'Dr. Rafiq Hasan', 'vet',
   'Vet clinic, surgery, dental', 'Gulshan 1, Dhaka', '+880 1744-778899',
   'care@rafiqclinic.com', 23.7806, 90.4167, 4.7, 88, 'verified', 700);

insert into public.services (provider_id, name, price, duration_min, popular) values
  ('00000000-0000-0000-0000-000000000001', 'Bath & grooming', 800, 45, false),
  ('00000000-0000-0000-0000-000000000001', 'Full grooming', 1500, 90, true),
  ('00000000-0000-0000-0000-000000000001', 'Nail trimming', 400, 30, false),
  ('00000000-0000-0000-0000-000000000002', 'Bath only', 280, 30, false),
  ('00000000-0000-0000-0000-000000000002', 'Full grooming', 1200, 90, true),
  ('00000000-0000-0000-0000-000000000003', 'General check-up', 500, 30, true),
  ('00000000-0000-0000-0000-000000000003', 'Annual vaccination', 1200, 30, false),
  ('00000000-0000-0000-0000-000000000004', 'Half-day daycare', 600, 240, false),
  ('00000000-0000-0000-0000-000000000004', 'Full-day daycare', 1000, 480, true),
  ('00000000-0000-0000-0000-000000000005', '30-min walk', 350, 30, true),
  ('00000000-0000-0000-0000-000000000005', 'Home visit sitting', 800, 60, false),
  ('00000000-0000-0000-0000-000000000006', 'Consultation', 700, 30, true),
  ('00000000-0000-0000-0000-000000000006', 'Dental cleaning', 2500, 60, false);

-- ---------------------------------------------------------------- make an admin
-- After registering your admin account in the app, run:
--   update public.profiles set role = 'admin' where email = 'you@example.com';

-- ---------------------------------------------------------------- later migrations
-- The files in supabase/migrations/ add newer features (logo/cover images,
-- forgot-email help, login tabs) and replace some rules above (booking and access
-- rules). On a brand-new project run all of them, in order, after this file.
