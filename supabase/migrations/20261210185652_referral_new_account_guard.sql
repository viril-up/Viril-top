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

  -- Only recently created accounts can claim an invite bonus. The click time
  -- is also checked, but is treated as client-supplied data, not as proof.
  if v_user_created_at is null
     or v_user_created_at < now() - interval '7 days'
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

revoke all on function public.viril_claim_referral(text, timestamptz) from public, anon;
grant execute on function public.viril_claim_referral(text, timestamptz) to authenticated;
