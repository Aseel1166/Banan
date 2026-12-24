-- Run this in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.chat_rooms (
    id uuid primary key,
    status text not null default 'active' check (status in ('active', 'ended')),
    deaf_connected boolean not null default false,
    hearing_connected boolean not null default false,
    created_at timestamptz not null default now(),
    ended_at timestamptz
);

alter table public.chat_rooms
    add column if not exists deaf_connected boolean not null default false;

alter table public.chat_rooms
    add column if not exists hearing_connected boolean not null default false;

create table if not exists public.chat_messages (
    id uuid primary key default gen_random_uuid(),
    room_id uuid not null references public.chat_rooms(id) on delete cascade,
    text text not null,
    sender text not null check (sender in ('deaf', 'hearing')),
    created_at timestamptz not null default now()
);

alter table public.chat_rooms enable row level security;
alter table public.chat_messages enable row level security;

-- Needed when the project does not grant Data API access to new tables automatically.
grant usage on schema public to anon;
grant select, insert on public.chat_rooms to anon;
grant select, insert on public.chat_messages to anon;

create or replace function public.request_room_id()
returns uuid
language sql stable
as $$
    select nullif(
        current_setting('request.headers', true)::json ->> 'x-room-id',
        ''
    )::uuid;
$$;

-- Each role is claimed by one client id, so the same device can rejoin
-- (refresh, reopen the link) while a third device is still rejected.
alter table public.chat_rooms
    add column if not exists deaf_client text;

alter table public.chat_rooms
    add column if not exists hearing_client text;

-- Replaces the older two-argument version.
drop function if exists public.join_chat_room(uuid, text);

create or replace function public.join_chat_room(
    p_room_id uuid,
    p_role text,
    p_client_id text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
    if p_role not in ('deaf', 'hearing') or coalesce(p_client_id, '') = '' then
        return false;
    end if;

    -- Create the room if the first phone has not registered it yet.
    insert into public.chat_rooms (id)
    values (p_room_id)
    on conflict (id) do nothing;

    update public.chat_rooms
    set deaf_connected = deaf_connected or p_role = 'deaf',
        hearing_connected = hearing_connected or p_role = 'hearing',
        deaf_client = case
            when p_role = 'deaf' then p_client_id
            else deaf_client
        end,
        hearing_client = case
            when p_role = 'hearing' then p_client_id
            else hearing_client
        end
    where id = p_room_id
      and status = 'active'
      and (
          (p_role = 'deaf' and (deaf_client is null or deaf_client = p_client_id))
          or
          (p_role = 'hearing' and (hearing_client is null or hearing_client = p_client_id))
      );

    return found;
end;
$$;

grant execute on function public.join_chat_room(uuid, text, text) to anon;

create or replace function public.end_chat_room(p_room_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
    update public.chat_rooms
    set status = 'ended',
        ended_at = now()
    where id = p_room_id
      and status = 'active';

    return found;
end;
$$;

grant execute on function public.end_chat_room(uuid) to anon;

drop policy if exists "anonymous room access" on public.chat_rooms;
drop policy if exists "anonymous message access" on public.chat_messages;
drop policy if exists "room header access" on public.chat_rooms;
drop policy if exists "message room header access" on public.chat_messages;

create policy "room header access"
on public.chat_rooms
for select
to anon
using (id = public.request_room_id());

create policy "room create access"
on public.chat_rooms
for insert
to anon
with check (id = public.request_room_id());

create policy "message room header access"
on public.chat_messages
for select
to anon
using (room_id = public.request_room_id());

create policy "message insert room header access"
on public.chat_messages
for insert
to anon
with check (room_id = public.request_room_id());

do $$
begin
    alter publication supabase_realtime add table public.chat_rooms;
exception when duplicate_object then null;
end $$;

do $$
begin
    alter publication supabase_realtime add table public.chat_messages;
exception when duplicate_object then null;
end $$;
