-- Run this in Supabase SQL Editor.
-- The room UUID is a capability in the QR URL. RLS only permits requests
-- that send the same room UUID in the x-room-id header.

create extension if not exists pgcrypto;

create table if not exists public.chat_rooms (
    id uuid primary key,
    status text not null default 'active' check (status in ('active', 'ended')),
    created_at timestamptz not null default now(),
    ended_at timestamptz
);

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
language sql
stable
as $$
    select nullif(
        current_setting('request.headers', true)::json ->> 'x-room-id',
        ''
    )::uuid;
$$;

drop policy if exists "anonymous room access" on public.chat_rooms;
drop policy if exists "anonymous message access" on public.chat_messages;
drop policy if exists "room header access" on public.chat_rooms;
drop policy if exists "message room header access" on public.chat_messages;

create policy "room header access"
on public.chat_rooms
for all
to anon
using (id = public.request_room_id())
with check (id = public.request_room_id());

create policy "message room header access"
on public.chat_messages
for all
to anon
using (room_id = public.request_room_id())
with check (room_id = public.request_room_id());

do $$
begin
    alter publication supabase_realtime add table public.chat_rooms;
exception
    when duplicate_object then null;
end $$;

do $$
begin
    alter publication supabase_realtime add table public.chat_messages;
exception
    when duplicate_object then null;
end $$;
