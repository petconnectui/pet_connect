-- ============================================================
-- PetConnect table 08: messages
-- Messages inside a chat.
--
-- REFERENCE ONLY: this table already exists in the database.
-- This is the code that created it (from schema.sql + migrations),
-- grouped by table so it is easy to read and explain.
-- Do not run it again on the live project.
-- ============================================================


-- 1) Table
create table public.messages (
  id         uuid primary key default gen_random_uuid(),
  chat_id    uuid not null references public.chats (id) on delete cascade,
  sender_id  uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  text       text not null,
  sent_at    timestamptz not null default now()
);

-- 2) Indexes (faster lookups)
create index on public.messages (chat_id, sent_at);

-- 3) Functions and triggers for this table
create or replace function public.touch_chat() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update chats set last_message = new.text, updated_at = now() where id = new.chat_id;
  return new;
end $$;

create trigger touch_chat after insert on public.messages
  for each row execute function public.touch_chat();

-- 4) Row Level Security: who can read / write
alter table public.messages enable row level security;

create policy "members read messages" on public.messages
  for select to authenticated
  using (exists (select 1 from chats c where c.id = chat_id
                 and (c.owner_id = auth.uid() or c.provider_id = my_provider_id())));

create policy "members send messages" on public.messages
  for insert to authenticated
  with check (sender_id = auth.uid()
              and exists (select 1 from chats c where c.id = chat_id
                          and (c.owner_id = auth.uid() or c.provider_id = my_provider_id())));
