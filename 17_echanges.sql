-- CASTING : echanges entre amis (d'apres les echanges de Kyara : cartes donnees / cartes voulues + monnaie,
-- un mot, expiration 48 h, accepter / refuser / annuler).
-- A lancer APRES 16_amis_profil.sql. A coller en entier dans Supabase > SQL Editor > New query > Run.
-- Peut etre relance sans risque.

insert into config(k,v) values ('trade_hours',48),('trade_max_cards',10),('trade_max_open',20) on conflict(k) do nothing;

create table if not exists trades(
  id bigserial primary key,
  from_id uuid not null references auth.users(id) on delete cascade,   -- celui qui propose
  to_id   uuid not null references auth.users(id) on delete cascade,   -- celui qui recoit la proposition
  give int[] not null default '{}',      -- cartes que from_id donne (une carte = un exemplaire)
  want int[] not null default '{}',      -- cartes que from_id demande a to_id
  give_pop int not null default 0,       -- Popcorns donnes par from_id
  want_pop int not null default 0,       -- Popcorns demandes a to_id
  msg text,
  status text not null default 'open' check (status in ('open','accepted','declined','cancelled','expired','failed')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  done_at timestamptz,
  check (from_id<>to_id));
create index if not exists trades_to on trades(to_id,status);
create index if not exists trades_from on trades(from_id,status);
alter table trades enable row level security;   -- pas de lecture directe : tout passe par les fonctions

-- vrai si uid a au moins k exemplaires de chaque carte de la liste (une carte peut revenir plusieurs fois)
create or replace function has_cards(uid uuid, cs int[]) returns boolean language sql stable security definer set search_path=public as $$
  select not exists(select 1 from (select c, count(*) k from unnest(cs) c group by c) x
    where coalesce((select qty from inv where user_id=uid and n=x.c),0) < x.k) $$;

create or replace function trades_expire() returns void language sql security definer set search_path=public as $$
  update trades set status='expired', done_at=now() where status='open' and expires_at<now() $$;

create or replace function trade_json(t trades) returns jsonb language sql stable security definer set search_path=public as $$
  select jsonb_build_object('id',t.id,'from',t.from_id,'to',t.to_id,
    'from_name',(select name from profiles where id=t.from_id),'to_name',(select name from profiles where id=t.to_id),
    'give',to_jsonb(t.give),'want',to_jsonb(t.want),'give_pop',t.give_pop,'want_pop',t.want_pop,'msg',t.msg,
    'status',t.status,'at',t.created_at,'expires',t.expires_at,'done',t.done_at,
    'ok',case when t.status='open' then has_cards(t.from_id,t.give) and has_cards(t.to_id,t.want) end) $$;

-- Mes echanges : recus et envoyes en cours, puis les 30 derniers termines
create or replace function my_trades() returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  perform trades_expire();
  return jsonb_build_object(
    'incoming',coalesce((select jsonb_agg(trade_json(t) order by t.created_at desc) from trades t where t.to_id=me and t.status='open'),'[]'::jsonb),
    'outgoing',coalesce((select jsonb_agg(trade_json(t) order by t.created_at desc) from trades t where t.from_id=me and t.status='open'),'[]'::jsonb),
    'history', coalesce((select jsonb_agg(trade_json(t) order by t.done_at desc) from (select * from trades where (from_id=me or to_id=me) and status<>'open' order by done_at desc nulls last limit 30) t),'[]'::jsonb));
end $$;

-- Proposer un echange a un ami
create or replace function propose_trade(to_ uuid, give int[], want int[], give_pop int default 0, want_pop int default 0, msg text default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid(); mx int := cfg('trade_max_cards'); t trades;
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  if to_=me then raise exception 'Tu ne peux pas échanger avec toi-même'; end if;
  if not are_friends(me,to_) then raise exception 'Vous devez être amis pour échanger'; end if;
  give := coalesce(give,'{}'); want := coalesce(want,'{}'); give_pop := greatest(coalesce(give_pop,0),0); want_pop := greatest(coalesce(want_pop,0),0);
  if cardinality(give)=0 and cardinality(want)=0 then raise exception 'Choisis au moins une carte'; end if;
  if cardinality(give)>mx or cardinality(want)>mx then raise exception 'Pas plus de % cartes de chaque côté', mx; end if;
  if give_pop>0 and want_pop>0 then raise exception 'Les Popcorns ne vont que dans un sens'; end if;
  if not has_cards(me,give) then raise exception 'Tu n''as plus une des cartes proposées'; end if;
  if not has_cards(to_,want) then raise exception 'Il n''a plus une des cartes demandées'; end if;
  if give_pop > (select popcorns from profiles where id=me) then raise exception 'Pas assez de Popcorns'; end if;
  if (select count(*) from trades where from_id=me and status='open') >= cfg('trade_max_open') then raise exception 'Trop d''échanges en attente : annule-en un'; end if;
  insert into trades(from_id,to_id,give,want,give_pop,want_pop,msg,expires_at)
    values(me,to_,give,want,give_pop,want_pop,nullif(left(trim(coalesce(msg,'')),200),''),now()+make_interval(hours=>cfg('trade_hours')))
    returning * into t;
  return trade_json(t);
end $$;

-- Accepter ou refuser un echange recu. A l'acceptation tout est reverifie puis bouge d'un coup.
create or replace function answer_trade(tid bigint, accept boolean) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid(); t trades; c int; a uuid; b uuid;
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  perform trades_expire();
  select * into t from trades where id=tid for update;
  if t.id is null or t.to_id<>me then raise exception 'Échange introuvable'; end if;
  if t.status<>'open' then raise exception 'Cet échange n''est plus en cours'; end if;
  if not accept then
    update trades set status='declined', done_at=now() where id=tid returning * into t;
    return trade_json(t);
  end if;
  -- verrou des deux comptes, toujours dans le meme ordre (pas d'interblocage)
  a := least(t.from_id,t.to_id); b := greatest(t.from_id,t.to_id);
  perform 1 from profiles where id=a for update; perform 1 from profiles where id=b for update;
  if not has_cards(t.from_id,t.give) or not has_cards(t.to_id,t.want)
     or t.give_pop > (select popcorns from profiles where id=t.from_id)
     or t.want_pop > (select popcorns from profiles where id=t.to_id) then
    update trades set status='failed', done_at=now() where id=tid;
    raise exception 'Une carte ou des Popcorns ne sont plus là : échange annulé';
  end if;
  perform set_config('casting.no_pull_log','1',true);   -- un echange n'est pas un gros tirage (voir 13_gros_tirages.sql)
  foreach c in array t.give loop
    update inv set qty=qty-1 where user_id=t.from_id and n=c;
    insert into inv(user_id,n,qty) values(t.to_id,c,1) on conflict(user_id,n) do update set qty=inv.qty+1;
  end loop;
  foreach c in array t.want loop
    update inv set qty=qty-1 where user_id=t.to_id and n=c;
    insert into inv(user_id,n,qty) values(t.from_id,c,1) on conflict(user_id,n) do update set qty=inv.qty+1;
  end loop;
  delete from inv where user_id in (t.from_id,t.to_id) and qty<=0;
  update profiles set popcorns=popcorns-t.give_pop+t.want_pop where id=t.from_id;
  update profiles set popcorns=popcorns+t.give_pop-t.want_pop where id=t.to_id;
  update trades set status='accepted', done_at=now() where id=tid returning * into t;
  -- les autres propositions qui demandaient une carte qui n'est plus la deviennent impossibles : elles restent
  -- visibles (ok=false) et echoueront proprement si quelqu'un les accepte.
  return trade_json(t) || jsonb_build_object('state',my_state());
end $$;

-- Annuler un echange que j'ai propose
create or replace function cancel_trade(tid bigint) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid(); t trades;
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  update trades set status='cancelled', done_at=now() where id=tid and from_id=me and status='open' returning * into t;
  if t.id is null then raise exception 'Échange introuvable ou déjà terminé'; end if;
  return trade_json(t);
end $$;

-- nombre d'echanges recus en attente (pastille)
create or replace function trades_waiting() returns int language sql security definer set search_path=public as $$
  select count(*)::int from trades where to_id=auth.uid() and status='open' and expires_at>now() $$;

revoke all on function has_cards(uuid,int[]), trades_expire(), trade_json(trades) from public, anon, authenticated;
revoke all on function my_trades(), propose_trade(uuid,int[],int[],int,int,text), answer_trade(bigint,boolean), cancel_trade(bigint), trades_waiting() from public;
grant execute on function my_trades(), propose_trade(uuid,int[],int[],int,int,text), answer_trade(bigint,boolean), cancel_trade(bigint), trades_waiting() to authenticated;
