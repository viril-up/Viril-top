-- Include every registered Viril profile in the Top 50, even before their first
-- seasonal XP event, and add one-time referral rewards for both participants.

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
  select
    p.user_id,
    coalesce(nullif(vpp.nickname, ''), nullif(p.nickname, ''),
             nullif(p.full_name, ''), 'Игрок Viril') as nickname,
    p.avatar_url,
    coalesce(vpp.avatar_index, 0) as avatar_index,
    coalesce(vpp.frame_index, -1) as frame_index,
    coalesce(sr.xp_earned, 0)::bigint as season_xp,
    row_number() over (
      order by coalesce(sr.xp_earned, 0) desc,
               coalesce(sr.updated_at, p.created_at) asc,
               p.user_id asc
    ) as rank_no
  from public.profiles p
  left join public.season_records sr
    on sr.user_id = p.user_id and sr.season_start = v_start
  left join public.viril_public_profiles vpp
    on vpp.user_id = p.user_id
  order by coalesce(sr.xp_earned, 0) desc,
           coalesce(sr.updated_at, p.created_at) asc,
           p.user_id asc
  limit 50;
end;
$$;

grant execute on function public.viril_global_leaderboard() to authenticated;
revoke all on function public.viril_global_leaderboard() from public, anon;

create table if not exists public.viril_referrals (
  invitee_id uuid primary key references auth.users(id) on delete cascade,
  referrer_id uuid not null references auth.users(id) on delete cascade,
  clicked_at timestamptz not null,
  created_at timestamptz not null default now(),
  invitee_reward_claimed_at timestamptz,
  referrer_reward_claimed_at timestamptz,
  constraint viril_referrals_no_self_invite check (invitee_id <> referrer_id)
);

create index if not exists viril_referrals_pending_referrer_idx
  on public.viril_referrals(referrer_id)
  where referrer_reward_claimed_at is null;

alter table public.viril_referrals enable row level security;
revoke all on public.viril_referrals from public, anon, authenticated;

create or replace function public.viril_claim_referral(
  p_referrer_public_id text,
  p_clicked_at timestamptz
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_invitee uuid := auth.uid();
  v_referrer uuid;
  v_user_created_at timestamptz;
begin
  if v_invitee is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;

  if p_referrer_public_id is null
     or p_referrer_public_id !~ '^[0-9]{4}$'
     or p_clicked_at is null
     or p_clicked_at > now() + interval '1 minute' then
    return 0;
  end if;

  select p.user_id
    into v_referrer
    from public.profiles p
   where lpad(p.public_id, 4, '0') = p_referrer_public_id
   limit 1;

  if v_referrer is null or v_referrer = v_invitee then
    return 0;
  end if;

  select u.created_at
    into v_user_created_at
    from auth.users u
   where u.id = v_invitee;

  -- The referral link must have been opened before this account was created,
  -- and registration must follow within 30 days.
  if v_user_created_at is null
     or v_user_created_at < p_clicked_at - interval '1 minute'
     or v_user_created_at > p_clicked_at + interval '30 days' then
    return 0;
  end if;

  insert into public.viril_referrals(invitee_id, referrer_id, clicked_at)
  values (v_invitee, v_referrer, p_clicked_at)
  on conflict (invitee_id) do nothing;

  if not found then
    return 0;
  end if;

  update public.viril_referrals
     set invitee_reward_claimed_at = now()
   where invitee_id = v_invitee
     and invitee_reward_claimed_at is null;

  return 1;
end;
$$;

create or replace function public.viril_claim_pending_referral_rewards()
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_reward integer;
begin
  if v_user is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;

  with claimed as (
    update public.viril_referrals
       set referrer_reward_claimed_at = now()
     where referrer_id = v_user
       and referrer_reward_claimed_at is null
     returning invitee_id
  )
  select count(*)::integer into v_reward from claimed;

  return coalesce(v_reward, 0);
end;
$$;

revoke all on function public.viril_claim_referral(text, timestamptz) from public, anon;
revoke all on function public.viril_claim_pending_referral_rewards() from public, anon;
grant execute on function public.viril_claim_referral(text, timestamptz) to authenticated;
grant execute on function public.viril_claim_pending_referral_rewards() to authenticated;
