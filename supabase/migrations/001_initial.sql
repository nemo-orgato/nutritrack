-- NutriTrack — PostgreSQL schema for Supabase
-- Run in Supabase SQL editor or via supabase db push

create extension if not exists "pgcrypto";

-- Profile (1:1 with auth.users)
create table public.profiles (
  id uuid references auth.users on delete cascade primary key,
  calorie_goal int not null default 2000,
  protein_goal int not null default 150,
  carbs_goal int not null default 200,
  fat_goal int not null default 65,
  name text not null default '',
  height text not null default '',
  weight_unit text not null default 'kg' check (weight_unit in ('kg', 'lbs')),
  updated_at timestamptz not null default now()
);

create table public.day_entries (
  user_id uuid not null references auth.users on delete cascade,
  date_key date not null,
  payload jsonb not null default '{}',
  updated_at timestamptz not null default now(),
  primary key (user_id, date_key)
);

create index day_entries_user_idx on public.day_entries (user_id);

create table public.weight_entries (
  user_id uuid not null references auth.users on delete cascade,
  date_key date not null,
  value_kg numeric not null,
  note text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, date_key)
);

create index weight_entries_user_idx on public.weight_entries (user_id);

create table public.custom_foods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  name text not null,
  calories int not null,
  serving text not null default '1 serving',
  protein numeric not null default 0,
  carbs numeric not null default 0,
  fat numeric not null default 0,
  position int not null default 0,
  updated_at timestamptz not null default now()
);

create index custom_foods_user_idx on public.custom_foods (user_id);

-- New user → profile row
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id)
  values (new.id);
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.day_entries enable row level security;
alter table public.weight_entries enable row level security;
alter table public.custom_foods enable row level security;

create policy "profiles_select_own" on public.profiles for select using (auth.uid() = id);
create policy "profiles_update_own" on public.profiles for update using (auth.uid() = id);

create policy "day_entries_all_own" on public.day_entries for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "weight_entries_all_own" on public.weight_entries for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "custom_foods_all_own" on public.custom_foods for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
