alter table public.viril_season_awards
  add column if not exists claimed_at timestamptz;

create or replace function public.viril_claim_season_rewards()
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
  -- Settle a previous season first if the calendar month has changed.
  perform public.viril_rollover_global_season();

  with claimed as (
    update public.viril_season_awards
       set claimed_at = now()
     where user_id = v_user and claimed_at is null
     returning reward_vcoins
  )
  select coalesce(sum(reward_vcoins), 0)::integer into v_reward from claimed;

  return coalesce(v_reward, 0);
end;
$$;

grant execute on function public.viril_claim_season_rewards() to authenticated;
