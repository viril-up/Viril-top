-- Monthly Global League: compact event ledger, leaderboard and season awards.
alter table public.season_records
  add column if not exists carried_xp bigint not null default 0;

create table if not exists public.viril_season_xp_events (
  user_id uuid not null references auth.users(id) on delete cascade,
  event_key text not null,
  xp integer not null check (xp between 1 and 100),
  is_active boolean not null default true,
  event_date date not null default (timezone('utc', now())::date),
  updated_at timestamptz not null default now(),
  primary key (user_id, event_key)
);

create index if not exists viril_season_xp_events_season_idx
  on public.viril_season_xp_events(event_date, user_id) where is_active;

create table if not exists public.viril_season_awards (
  user_id uuid not null references auth.users(id) on delete cascade,
  season_start date not null,
  final_rank integer not null check (final_rank between 1 and 3),
  reward_vcoins integer not null check (reward_vcoins in (10,20,30)),
  created_at timestamptz not null default now(),
  primary key (user_id, season_start),
  unique (season_start, final_rank)
);

alter table public.viril_season_xp_events enable row level security;
alter table public.viril_season_awards enable row level security;
revoke all on public.viril_season_xp_events from anon, authenticated;
revoke all on public.viril_season_awards from anon, authenticated;

create or replace function public.viril_season_start(p_date date default (timezone('utc', now())::date))
returns date language sql immutable
as $$
  select date_trunc('month', p_date::timestamp)::date;
$$;

create or replace function public.viril_rollover_global_season()
returns date
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_current date := public.viril_season_start();
  v_previous date := (public.viril_season_start() - interval '1 month')::date;
begin
  -- Freeze last season's podium exactly once and issue its rewards.
  if exists (select 1 from public.season_records where season_start = v_previous) then
    insert into public.viril_season_awards(user_id, season_start, final_rank, reward_vcoins)
    select ranked.user_id, v_previous, ranked.rank_no,
           case ranked.rank_no when 1 then 30 when 2 then 20 else 10 end
    from (
      select sr.user_id,
             row_number() over (order by sr.xp_earned desc, sr.updated_at asc, sr.user_id asc) as rank_no
      from public.season_records sr
      where sr.season_start = v_previous
    ) ranked
    where ranked.rank_no <= 3
    on conflict do nothing;
  end if;

  -- Carry at most 100 XP into the new monthly season; lifetime XP is untouched.
  insert into public.season_records(user_id, season_start, xp_earned, carried_xp, updated_at)
  select sr.user_id, v_current, least(100, sr.xp_earned), least(100, sr.xp_earned), now()
  from public.season_records sr
  where sr.season_start = v_previous and sr.xp_earned >= 100
  on conflict (user_id, season_start) do nothing;

  return v_current;
end;
$$;

create or replace function public.viril_record_season_xp(
  p_event_key text,
  p_xp integer,
  p_is_active boolean default true
)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_start date;
  v_total bigint;
begin
  if v_user is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;
  if p_event_key is null or length(trim(p_event_key)) < 3 or length(p_event_key) > 180 then
    raise exception 'Invalid event key';
  end if;
  if p_xp < 1 or p_xp > 100 then
    raise exception 'XP event must be between 1 and 100';
  end if;

  v_start := public.viril_rollover_global_season();

  insert into public.viril_season_xp_events(user_id, event_key, xp, is_active, event_date, updated_at)
  values (v_user, trim(p_event_key), p_xp, p_is_active,
          timezone('utc', now())::date, now())
  on conflict (user_id, event_key) do update
    set xp = excluded.xp,
        is_active = excluded.is_active,
        event_date = case when excluded.is_active then excluded.event_date
                          else public.viril_season_xp_events.event_date end,
        updated_at = now();

  insert into public.season_records(user_id, season_start, xp_earned, carried_xp, updated_at)
  values (v_user, v_start, 0, 0, now())
  on conflict (user_id, season_start) do nothing;

  update public.season_records sr
  set xp_earned = sr.carried_xp + coalesce((
        select sum(ev.xp)::bigint
        from public.viril_season_xp_events ev
        where ev.user_id = v_user
          and ev.is_active
          and ev.event_date >= v_start
          and ev.event_date < (v_start + interval '1 month')::date
      ), 0),
      updated_at = now()
  where sr.user_id = v_user and sr.season_start = v_start
  returning sr.xp_earned into v_total;

  return coalesce(v_total, 0);
end;
$$;

create or replace function public.viril_global_leaderboard()
returns table (
  user_id uuid,
  nickname text,
  avatar_url text,
  avatar_index integer,
  frame_index integer,
  season_xp bigint,
  rank_no bigint
)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_start date;
begin
  if auth.uid() is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;
  v_start := public.viril_rollover_global_season();

  return query
  select sr.user_id,
         coalesce(nullif(vpp.nickname, ''), nullif(p.nickname, ''), nullif(p.full_name, ''), 'Игрок Viril'),
         p.avatar_url,
         coalesce(vpp.avatar_index, 0),
         coalesce(vpp.frame_index, -1),
         sr.xp_earned,
         row_number() over (order by sr.xp_earned desc, sr.updated_at asc, sr.user_id asc)
  from public.season_records sr
  left join public.profiles p on p.user_id = sr.user_id
  left join public.viril_public_profiles vpp on vpp.user_id = sr.user_id
  where sr.season_start = v_start
  order by sr.xp_earned desc, sr.updated_at asc, sr.user_id asc
  limit 50;
end;
$$;

create or replace function public.viril_my_season_result()
returns table (season_start date, season_xp bigint, carried_xp bigint, rank_no bigint)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_start date;
begin
  if auth.uid() is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;
  v_start := public.viril_rollover_global_season();
  return query
  select v_start, coalesce(sr.xp_earned, 0), coalesce(sr.carried_xp, 0),
         (select count(*) + 1 from public.season_records other
          where other.season_start = v_start and
            (other.xp_earned > coalesce(sr.xp_earned,0) or
             (other.xp_earned = coalesce(sr.xp_earned,0) and other.updated_at < coalesce(sr.updated_at, now()))))
  from (select 1) seed
  left join public.season_records sr on sr.user_id = auth.uid() and sr.season_start = v_start;
end;
$$;

grant execute on function public.viril_record_season_xp(text, integer, boolean) to authenticated;
grant execute on function public.viril_global_leaderboard() to authenticated;
grant execute on function public.viril_my_season_result() to authenticated;
revoke all on function public.viril_rollover_global_season() from public, anon, authenticated;
