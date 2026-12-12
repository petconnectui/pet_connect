-- ============================================================
-- PetConnect table 09: reviews
-- Ratings and reviews after a completed booking.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
--
-- Some rules below were replaced by supabase/migrations/005_booking_and_access_rules.sql.
-- ============================================================


-- 1) Table
create table public.reviews (
  id           uuid primary key default gen_random_uuid(),
  booking_id   uuid unique references public.bookings (id) on delete cascade,
  owner_id     uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  provider_id  uuid not null references public.providers (id) on delete cascade,
  stars        int not null check (stars between 1 and 5),
  text         text not null default '',
  created_at   timestamptz not null default now()
);

-- 2) Functions and triggers for this table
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

-- 3) Row Level Security: who can read / write
alter table public.reviews enable row level security;

create policy "read reviews" on public.reviews
  for select to authenticated using (true);

create policy "owner reviews completed booking" on public.reviews
  for insert to authenticated
  with check (owner_id = auth.uid()
              and exists (select 1 from bookings b where b.id = booking_id
                          and b.owner_id = auth.uid() and b.status = 'completed'));
