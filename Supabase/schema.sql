-- Run this once in Supabase SQL Editor.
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

create policy "anonymous room access"
on public.chat_rooms for all
to anon
using (true)
with check (true);

create policy "anonymous message access"
on public.chat_messages for all
to anon
using (true)
with check (true);

alter publication supabase_realtime add table public.chat_rooms;
alter publication supabase_realtime add table public.chat_messages;
