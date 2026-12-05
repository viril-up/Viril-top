-- Public, aggregate-only Viril member cards.
-- Private goals, journal entries, messages and full progress snapshots stay private.
create table if not exists public.viril_public_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null default 'Путник',
  bio text not null default '',
  avatar_index integer not null default 0 check (avatar_index between -1 and 19),
  frame_index integer not null default 0 check (frame_index between -1 and 7),
  xp integer not null default 0 check (xp >= 0),
  level integer not null default 1 check (level between 1 and 180),
  league_number integer not null default 1 check (league_number between 1 and 60),
  league_name text not null default 'Железная',
  epoch_number integer not null default 1 check (epoch_number between 1 and 5),
  epoch_name text not null default 'СТАНОВЛЕНИЕ',
  active_days integer not null default 0 check (active_days >= 0),
  completed_tasks integer not null default 0 check (completed_tasks >= 0),
  completed_goals integer not null default 0 check (completed_goals >= 0),
  completed_steps integer not null default 0 check (completed_steps >= 0),
  habit_completions integer not null default 0 check (habit_completions >= 0),
  achievement_count integer not null default 0 check (achievement_count >= 0),
  achievements jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.viril_public_profiles enable row level security;
revoke all on public.viril_public_profiles from anon;
grant select, insert, update on public.viril_public_profiles to authenticated;

drop policy if exists viril_public_profiles_read_members on public.viril_public_profiles;
create policy viril_public_profiles_read_members on public.viril_public_profiles
for select to authenticated
using ((select auth.uid()) is not null and (auth.jwt() ->> 'is_anonymous') is distinct from 'true');

drop policy if exists viril_public_profiles_insert_own on public.viril_public_profiles;
create policy viril_public_profiles_insert_own on public.viril_public_profiles
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and (auth.jwt() ->> 'is_anonymous') is distinct from 'true'
);

drop policy if exists viril_public_profiles_update_own on public.viril_public_profiles;
create policy viril_public_profiles_update_own on public.viril_public_profiles
for update to authenticated
using (
  user_id = (select auth.uid())
  and (auth.jwt() ->> 'is_anonymous') is distinct from 'true'
)
with check (
  user_id = (select auth.uid())
  and (auth.jwt() ->> 'is_anonymous') is distinct from 'true'
);

create index if not exists viril_public_profiles_league_idx
  on public.viril_public_profiles(league_number desc, xp desc);
