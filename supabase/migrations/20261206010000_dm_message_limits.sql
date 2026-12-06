-- Enforce Viril direct-message limits on the database, not only in the client.
create or replace function public.viril_enforce_dm_message_limits()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_last_message_at timestamptz;
begin
  if v_user is null or (auth.jwt() ->> 'is_anonymous') = 'true' then
    raise exception 'Authentication required';
  end if;

  if new.sender_id is distinct from v_user then
    raise exception 'Invalid message sender';
  end if;

  new.created_at := clock_timestamp();

  if new.body is null or char_length(btrim(new.body)) = 0 then
    raise exception 'DM message cannot be empty';
  end if;

  if char_length(btrim(new.body)) > 30 then
    raise exception 'DM message too long: maximum 30 characters';
  end if;

  -- Serialize sends by the same account to prevent simultaneous requests bypassing the cooldown.
  perform 1 from auth.users where id = v_user for update;

  select m.created_at
    into v_last_message_at
    from public.dm_messages m
   where m.sender_id = v_user
     and m.conversation_id = new.conversation_id
   order by m.created_at desc
   limit 1;

  if v_last_message_at is not null
     and v_last_message_at > now() - interval '30 seconds' then
    raise exception 'DM message rate limit: wait 30 seconds between messages';
  end if;

  return new;
end;
$$;

drop trigger if exists viril_dm_message_limits on public.dm_messages;
create trigger viril_dm_message_limits
before insert on public.dm_messages
for each row execute function public.viril_enforce_dm_message_limits();

revoke all on function public.viril_enforce_dm_message_limits() from public, anon, authenticated;
