-- PetConnect migration 003: "Forgot email?" help.
-- Safe to run more than once. Only ADDS a table and a function; nothing is deleted.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.

-- 1) Email hint by phone number.
-- Returns a hidden hint like "sa****@gmail.com", never the full email.
-- Phone numbers are compared by their last 10 digits, so
-- "01712345678", "+880 1712-345678" and "8801712345678" all match.
create or replace function public.email_hint(p_phone text)
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  digits text := right(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), 10);
  found  text;
  local  text;
  domain text;
begin
  if length(digits) < 10 then
    return null;
  end if;

  select p.email into found
  from public.profiles p
  where right(regexp_replace(p.phone, '\D', '', 'g'), 10) = digits
    and p.email <> ''
  order by p.created_at
  limit 1;

  if found is null then
    return null;
  end if;

  local  := split_part(found, '@', 1);
  domain := split_part(found, '@', 2);
  return left(local, least(2, length(local))) || repeat('*', greatest(length(local) - 2, 3)) || '@' || domain;
end $$;

revoke all on function public.email_hint(text) from public;
grant execute on function public.email_hint(text) to anon, authenticated;

-- 2) "I still can't find my account" requests for the admin.
create table if not exists public.account_help_requests (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (length(name) between 1 and 80),
  phone       text not null check (length(phone) between 6 and 30),
  message     text not null default '' check (length(message) <= 500),
  status      text not null default 'open' check (status in ('open', 'done')),
  created_at  timestamptz not null default now()
);

alter table public.account_help_requests enable row level security;

drop policy if exists "anyone asks for help" on public.account_help_requests;
drop policy if exists "admin reads help" on public.account_help_requests;
drop policy if exists "admin updates help" on public.account_help_requests;

-- Anyone (even logged out) can send a request, but only as 'open'.
create policy "anyone asks for help" on public.account_help_requests
  for insert to anon, authenticated
  with check (status = 'open');
create policy "admin reads help" on public.account_help_requests
  for select to authenticated using (public.is_admin());
create policy "admin updates help" on public.account_help_requests
  for update to authenticated using (public.is_admin());

grant insert on public.account_help_requests to anon, authenticated;
grant select, update on public.account_help_requests to authenticated;

do $$
begin
  alter publication supabase_realtime add table public.account_help_requests;
exception when duplicate_object then null;
end $$;
