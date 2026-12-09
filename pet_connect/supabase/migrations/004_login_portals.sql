-- PetConnect migration 004: separate Pet Owner and Service Provider logins.
-- Safe to run more than once. Only ADDS a function; nothing is deleted.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
--
-- The app calls login_portal('owner') from the Pet Owner form and
-- login_portal('provider') from the Service Provider form, right after the
-- password (or Google) check. The database decides, not the app:
--   'ok'            -> role matches (or a brand-new account gets this role, once)
--   'wrong:provider'/'wrong:owner'/'wrong:admin' -> the app signs out and shows an error
--   'blocked'       -> account blocked by an admin
create or replace function public.login_portal(p_portal text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  r text;
  s text;
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  if p_portal not in ('owner', 'provider') then
    raise exception 'Unknown login type';
  end if;

  select role, status into r, s from public.profiles where id = auth.uid();

  if s = 'blocked' then
    return 'blocked';
  end if;

  -- New account that has not chosen yet: the login form it used decides (one time only).
  if r is null then
    update public.profiles set role = p_portal where id = auth.uid() and role is null;
    return 'ok';
  end if;

  if r = p_portal then
    return 'ok';
  end if;
  return 'wrong:' || r;
end $$;

revoke all on function public.login_portal(text) from public;
grant execute on function public.login_portal(text) to authenticated;
revoke execute on function public.login_portal(text) from anon;
