-- Belief Fitness — client roster schema.
-- Run this once in Supabase SQL Editor (Project -> SQL Editor -> New query -> Run).

create extension if not exists pgcrypto;

create table if not exists clients (
  id uuid primary key default gen_random_uuid(),
  token uuid not null default gen_random_uuid() unique,
  email text not null,
  name text,
  program_id text not null check (program_id in ('recomp','athletic')),
  age int,
  height_cm numeric,
  weight_kg numeric,
  sex text check (sex in ('m','f')),
  activity numeric default 1.55,
  goal text check (goal in ('cut','recomp','bulk')) default 'recomp',
  created_at timestamptz not null default now()
);

alter table clients enable row level security;

-- You (logged into admin.html via Supabase Auth) get full read/write.
create policy "admin_full_access" on clients
  for all
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

-- Public/anon clients CANNOT query the table directly (no anon policy above).
-- Instead they call this function with their token, which returns only
-- their own row's fields — never the whole table, never other clients' emails.
create or replace function get_client_by_token(p_token uuid)
returns table (
  name text, program_id text, age int, height_cm numeric,
  weight_kg numeric, sex text, activity numeric, goal text
)
language sql
security definer
set search_path = public
as $$
  select name, program_id, age, height_cm, weight_kg, sex, activity, goal
  from clients
  where token = p_token
  limit 1;
$$;

grant execute on function get_client_by_token(uuid) to anon;
