-- PetConnect migration 002: own images for providers and pet owners.
-- Safe to run more than once. Only ADDS columns; nothing is deleted or changed.
-- Run it once in Supabase: SQL Editor -> New query -> paste -> Run.

-- Provider branding: logo (round), cover (wide banner) and a photo gallery.
alter table public.providers add column if not exists logo_url  text;
alter table public.providers add column if not exists cover_url text;
alter table public.providers add column if not exists gallery   text[] not null default '{}';

-- Pet owner profile banner (photo_url already exists for the round photo).
alter table public.profiles  add column if not exists cover_url text;
