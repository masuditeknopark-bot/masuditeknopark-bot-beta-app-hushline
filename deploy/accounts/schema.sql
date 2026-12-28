begin;

create schema if not exists hushline;
revoke all on schema hushline from public, anon, authenticated;

create table hushline.wallets (
  player uuid primary key references auth.users(id) on delete cascade,
  balance bigint not null default 0 check (balance >= 0)
);
create table hushline.catalog (
  character_id integer primary key,
  price integer not null check (price > 0)
);
insert into hushline.catalog values (2,1560),(3,600),(4,600),(5,2280),
  (6,2640),(7,2300),(8,800),(9,700);
create table hushline.unlocks (
  player uuid references hushline.wallets(player) on delete cascade,
  character_id integer references hushline.catalog,
  primary key (player, character_id)
);
create table hushline.rewards (
  award_id uuid primary key,
  player uuid not null references hushline.wallets(player) on delete cascade,
  amount integer not null check (amount between 1 and 155)
);

create function public.hushline_progress() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  result jsonb;
begin
  if uid is null then raise exception 'Sign-in required' using errcode = '28000'; end if;
  insert into hushline.wallets(player) values (uid) on conflict do nothing;
  select jsonb_build_object('balance', w.balance, 'unlocks',
    coalesce((select jsonb_agg(u.character_id order by u.character_id)
      from hushline.unlocks u where u.player = uid), '[]'::jsonb))
    into result from hushline.wallets w where w.player = uid;
  return result;
end;
$$;

create function public.hushline_buy(character_to_buy integer) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  cost integer;
  funds bigint;
begin
  if uid is null then raise exception 'Sign-in required' using errcode = '28000'; end if;
  select price into cost from hushline.catalog where character_id = character_to_buy;
  if not found then raise exception 'Invalid character' using errcode = '22023'; end if;
  insert into hushline.wallets(player) values (uid) on conflict do nothing;
  select balance into funds from hushline.wallets where player = uid for update;
  if not exists(select from hushline.unlocks where player = uid and character_id = character_to_buy) then
    if funds < cost then raise exception 'Insufficient points' using errcode = '22023'; end if;
    update hushline.wallets set balance = balance - cost where player = uid;
    insert into hushline.unlocks values (uid, character_to_buy);
  end if;
  return public.hushline_progress();
end;
$$;

create function public.hushline_reward(recipient uuid, event_id uuid, points integer) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into hushline.wallets(player) values (recipient) on conflict do nothing;
  insert into hushline.rewards values (event_id, recipient, points) on conflict do nothing;
  if found then
    update hushline.wallets set balance = balance + points where player = recipient;
  elsif not exists(select from hushline.rewards where award_id = event_id
      and player = recipient and amount = points) then
    raise exception 'Reward event conflict' using errcode = '22023';
  end if;
end;
$$;

revoke all on function public.hushline_progress(), public.hushline_buy(integer),
  public.hushline_reward(uuid,uuid,integer) from public, anon, authenticated, service_role;
grant execute on function public.hushline_progress(), public.hushline_buy(integer) to authenticated;
grant execute on function public.hushline_reward(uuid,uuid,integer) to service_role;
commit;
