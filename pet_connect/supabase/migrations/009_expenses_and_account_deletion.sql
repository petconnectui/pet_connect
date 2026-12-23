-- PetConnect migration 009: provider expenses, and deleting your own account.
-- Safe to run more than once. Only ADDS a table, a function and rules; no row is deleted.
-- Run once in Supabase after 008: SQL Editor -> New query -> paste -> Run.

begin;

-- ---------------------------------------------------------------- 1. expenses
-- Private to the business: not even admins can read them.

create table if not exists public.expenses (
  id           uuid primary key default gen_random_uuid(),
  provider_id  uuid not null default public.my_provider_id() references public.providers (id) on delete cascade,
  type         text not null check (type in ('supplies', 'staff', 'rent', 'bills', 'repair', 'other')),
  amount       int not null check (amount between 1 and 100000000),
  date         date not null default (now() at time zone 'Asia/Dhaka')::date,
  note         text not null default '' check (length(note) <= 200),
  repeats      boolean not null default false,   -- counted again every month
  repeat_until date,                             -- null while it is still repeating
  created_at   timestamptz not null default now()
);
create index if not exists expenses_provider_date on public.expenses (provider_id, date);

alter table public.expenses enable row level security;

drop policy if exists "provider manages own expenses" on public.expenses;
create policy "provider manages own expenses" on public.expenses
  for all to authenticated
  using (provider_id = my_provider_id()) with check (provider_id = my_provider_id());
drop policy if exists "active accounts only" on public.expenses;
create policy "active accounts only" on public.expenses as restrictive for all to authenticated
  using ((select public.is_active())) with check ((select public.is_active()));

revoke all on public.expenses from anon, authenticated;
grant select, insert, update, delete on public.expenses to authenticated;

-- ---------------------------------------------------------------- 2. delete my account
-- Deletes the caller's login. Their profile, pets, bookings, chats and business go with it.

create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  if is_admin() then
    raise exception 'Admin accounts cannot be deleted in the app';
  end if;
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- The app removes the person's own files first.
drop policy if exists "list own files" on storage.objects;
create policy "list own files" on storage.objects
  for select to authenticated
  using (bucket_id in ('media', 'documents') and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "delete own files" on storage.objects;
create policy "delete own files" on storage.objects
  for delete to authenticated
  using (bucket_id in ('media', 'documents') and (storage.foldername(name))[1] = auth.uid()::text);

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Expenses table', to_regclass('public.expenses') is not null),
  ('Expenses are private',
   (select count(*) = 2 from pg_policies where schemaname = 'public' and tablename = 'expenses')
   and not has_table_privilege('anon', 'public.expenses', 'select')),
  ('Delete my account',
   has_function_privilege('authenticated', 'public.delete_my_account()', 'execute')
   and not has_function_privilege('anon', 'public.delete_my_account()', 'execute')),
  ('Own files can be removed',
   (select count(*) = 2 from pg_policies where schemaname = 'storage' and policyname in ('list own files', 'delete own files')))
) as checks (rule, ok);
