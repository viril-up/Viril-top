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

  insert into public.season_records(user_id, season_start, xp_earned, carried_xp, updated_at)
  select sr.user_id, v_current, least(100, sr.xp_earned), least(100, sr.xp_earned), now()
  from public.season_records sr
  where sr.season_start = v_previous and sr.xp_earned >= 100
  on conflict (user_id, season_start) do nothing;

  -- Keep only current and immediately previous month's event and ranking rows.
  delete from public.viril_season_xp_events where event_date < v_previous;
  delete from public.season_records where season_start < v_previous;

  return v_current;
end;
$$;