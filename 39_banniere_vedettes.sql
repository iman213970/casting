-- 39_banniere_vedettes.sql — Kyara 3.0 : bannière limitée avec vedettes
-- Comme la bannière « Cyberpunk » de Kyara : un booster spécial, payant, pendant quelques jours.
-- Sur chaque Épique, Légendaire ou Mythique tirée, 1 chance sur 2 que ce soit une vedette de la bannière
-- (de la même rareté). 10 ouvertures par jour au plus. La garantie Mythique et les bonus L/M marchent comme d'habitude.
-- Relançable. À lancer après 9, 10 et 26.

create table if not exists banners(
  id text primary key,
  title text not null,
  color text not null default '#ff4b2b',
  cards int[] not null,              -- les vedettes (numéros de cartes)
  price int not null default 225,    -- Popcorns par booster
  daily_max int not null default 10, -- ouvertures par jour et par joueur
  star_chance numeric not null default 0.5,
  starts date not null,
  ends date not null                 -- dernier jour inclus (heure de Paris)
);
create table if not exists banner_opens(
  user_id uuid not null references auth.users on delete cascade,
  bid text not null references banners on delete cascade,
  day date not null,
  n int not null default 0,
  primary key(user_id,bid,day)
);
alter table banners enable row level security;
alter table banner_opens enable row level security;

-- 1re bannière : Friends, du 1er au 15 janvier 2027 : ses 6 Mythiques, 4 Légendaires et 5 Épiques
insert into banners(id,title,color,cards,starts,ends) values
 ('friends-2027-01','Friends','#f7c61b',
  array[15,16,17,31,32,33,10893,10894,10895,10896,10897,10898,10899,10900,10901]::int[],
  date '2027-01-01', date '2027-01-15')
on conflict(id) do nothing;

create or replace function my_banners() returns jsonb language sql security definer set search_path=public stable as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',b.id,'title',b.title,'color',b.color,'cards',to_jsonb(b.cards),
    'price',b.price,'daily_max',b.daily_max,'chance',b.star_chance,'ends',b.ends,
    'left',b.daily_max-coalesce((select o.n from banner_opens o where o.user_id=auth.uid() and o.bid=b.id and o.day=today_fr()),0))
    order by b.ends),'[]'::jsonb)
  from banners b where today_fr() between b.starts and b.ends
$$;

drop function if exists open_banner(text,int);
create or replace function open_banner(p_bid text, qty int default 1) returns jsonb
language plpgsql security definer set search_path=public as $$
declare p profiles; bn banners; used int; price int; b int; i int; c int; picks int[]; slots text := 'CCCUR';
        pity_hit bool; has bool; was_owned bool; seen int[] := '{}'; sm int; cres jsonb; all_b jsonb := '[]'::jsonb;
        gain int := 0; bonus int; cr text; n_e int := 0; n_l int := 0; n_m int := 0; n_new int := 0; star bool; st int;
begin
  if qty < 1 or qty > 10 then raise exception 'Quantité invalide'; end if;
  select * into bn from banners where id=p_bid;
  if bn.id is null or today_fr() not between bn.starts and bn.ends then raise exception 'Cette bannière est terminée'; end if;
  perform refill(auth.uid());
  select * into p from profiles where id=auth.uid() for update;
  if p.id is null then raise exception 'Connecte-toi'; end if;
  select coalesce((select n from banner_opens where user_id=p.id and banner_opens.bid=bn.id and banner_opens.day=today_fr()),0) into used;
  if used + qty > bn.daily_max then
    raise exception 'Plus que % ouverture% aujourd’hui sur cette bannière', greatest(bn.daily_max-used,0), case when bn.daily_max-used>1 then 's' else '' end;
  end if;
  price := bn.price * qty;
  if p.popcorns < price then raise exception 'Pas assez de Popcorns'; end if;
  update profiles set popcorns=popcorns-price where id=p.id;
  insert into banner_opens(user_id,bid,day,n) values(p.id,bn.id,today_fr(),qty)
    on conflict(user_id,bid,day) do update set n=banner_opens.n+qty;

  sm := p.since_mythic;
  for b in 1..qty loop
    picks := '{}'; pity_hit := sm+1 >= cfg('pity');
    for i in 1..length(slots) loop picks := picks || pick_slot(substr(slots,i,1), null); end loop;
    if pity_hit and not exists(select 1 from cards where n=any(picks) and r='M') then
      c := pick_card_r('M',null); if c is not null then picks[length(slots)] := c; end if;
    end if;
    -- vedettes : 1 chance sur 2 sur chaque E/L/M, remplacée par une vedette de la même rareté
    for i in 1..array_length(picks,1) loop
      select r into cr from cards where n=picks[i];
      if cr in ('E','L','M') and random() < bn.star_chance then
        select n into st from cards where n=any(bn.cards) and r=cr order by random() limit 1;
        if st is not null then picks[i] := st; end if;
      end if;
    end loop;
    has := exists(select 1 from cards where n=any(picks) and r='M');
    cres := '[]'::jsonb;
    foreach c in array picks loop
      was_owned := exists(select 1 from inv where user_id=p.id and n=c) or c=any(seen);
      seen := seen || c;
      insert into inv(user_id,n,qty) values(p.id,c,1) on conflict(user_id,n) do update set qty=inv.qty+1;
      select r into cr from cards where n=c;
      if cr in ('E','L','M') then n_e := n_e+1; end if;
      if cr='L' then n_l := n_l+1; end if;
      if cr='M' then n_m := n_m+1; end if;
      if not was_owned then n_new := n_new+1; end if;
      bonus := case when cr='L' then cfg('bonus_L') when cr='M' then cfg('bonus_M') else 0 end;
      gain := gain + bonus;
      star := c = any(bn.cards);
      cres := cres || jsonb_build_object('n',c,'new',not was_owned,'bonus',bonus,'star',star);
    end loop;
    sm := case when has then 0 else sm+1 end;
    all_b := all_b || jsonb_build_object('cards',cres,'pity_hit',pity_hit and has,'golden',false,'god',false);
  end loop;
  update profiles set boosters=boosters+qty, since_mythic=sm, popcorns=popcorns+gain where id=p.id;
  perform q_bump(p.id,'open',qty); perform q_bump(p.id,'pull_E',n_e); perform q_bump(p.id,'pull_L',n_l);
  perform q_bump(p.id,'pull_M',n_m); perform q_bump(p.id,'new',n_new);
  return jsonb_build_object('boosters',all_b,'gain',gain,'state',my_state(),'banners',my_banners());
end $$;

revoke all on function my_banners(), open_banner(text,int) from public, anon;
grant execute on function my_banners(), open_banner(text,int) to authenticated;
