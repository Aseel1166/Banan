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

create or replace function public.request_room_id()
returns uuid
language sql stable
as $$
    select nullif(
        current_setting('request.headers', true)::json ->> 'x-room-id',
        ''
    )::uuid;
$$;

create or replace function public.join_chat_room(
    p_room_id uuid,
    p_role text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
    joined boolean := false;
begin
    if p_role not in ('deaf', 'hearing') then
        return false;
    end if;

    update public.chat_rooms
    set deaf_connected = case
            when p_role = 'deaf' then true
            else deaf_connected
        end,
        hearing_connected = case
            when p_role = 'hearing' then true
            else hearing_connected
        end
    where id = p_room_id
      and status = 'active'
      and (
          (p_role = 'deaf' and deaf_connected = false)
          or
          (p_role = 'hearing' and hearing_connected = false)
      );

    if found then
        return true;
    end if;

    return false;
end;
$$;

grant execute on function public.join_chat_room(uuid, text) to anon;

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
