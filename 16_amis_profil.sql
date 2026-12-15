-- CASTING : amis + profil d'un joueur (d'apres Kyara : /amis et /profil/<id>).
-- Regle decidee : la collection et les envies sont visibles par tous tes amis, d'office.
-- Un joueur qui n'est pas ton ami ne montre que son nom, ses chiffres et sa vitrine.
-- A coller en entier dans Supabase > SQL Editor > New query > Run. Peut etre relance sans risque.

create table if not exists friends(
  a uuid not null references auth.users(id) on delete cascade,   -- celui qui demande
  b uuid not null references auth.users(id) on delete cascade,   -- celui qui recoit
  ok boolean not null default false,                              -- true = amis
  created_at timestamptz not null default now(),
  primary key(a,b),
  check (a<>b));
create index if not exists friends_b on friends(b);
alter table friends enable row level security;   -- pas de lecture directe : tout passe par les fonctions

create or replace function are_friends(x uuid, y uuid) returns boolean language sql security definer set search_path=public stable as $$
  select exists(select 1 from friends where ok and ((a=x and b=y) or (a=y and b=x))) $$;

-- Renommee (valeurs du classement Kyara) : C1 U2 R5 E15 L50 M200, par carte differente
create or replace function renown(uid uuid) returns int language sql security definer set search_path=public stable as $$
  select coalesce(sum(case c.r when 'C' then 1 when 'U' then 2 when 'R' then 5 when 'E' then 15 when 'L' then 50 when 'M' then 200 else 0 end),0)::int
    from inv i join cards c on c.n=i.n where i.user_id=uid and i.qty>0 $$;

-- petite fiche d'un joueur (pour les listes)
create or replace function player_card(uid uuid) returns jsonb language sql security definer set search_path=public stable as $$
  select jsonb_build_object('id',p.id,'name',p.name,
    'uniq',(select count(*) from inv where user_id=p.id and qty>0),
    'renown',renown(p.id))
  from profiles p where p.id=uid $$;

-- Recherche par pseudo (3 lettres min, 12 resultats)
create or replace function find_players(q text) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  if length(trim(coalesce(q,''))) < 2 then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(player_card(p.id) || jsonb_build_object('rel',
      case when are_friends(me,p.id) then 'ami'
           when exists(select 1 from friends where a=me and b=p.id) then 'envoyee'
           when exists(select 1 from friends where a=p.id and b=me) then 'recue' else '' end) order by p.name)
    from (select id,name from profiles where id<>me and name ilike '%'||trim(q)||'%' order by name limit 12) p),'[]'::jsonb);
end $$;

-- Mes amis + demandes recues / envoyees
create or replace function my_friends() returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  return jsonb_build_object(
    'friends', coalesce((select jsonb_agg(player_card(case when a=me then b else a end) order by created_at) from friends where ok and (a=me or b=me)),'[]'::jsonb),
    'incoming',coalesce((select jsonb_agg(player_card(a) order by created_at desc) from friends where not ok and b=me),'[]'::jsonb),
    'outgoing',coalesce((select jsonb_agg(player_card(b) order by created_at desc) from friends where not ok and a=me),'[]'::jsonb));
end $$;

-- Demander en ami (si l'autre m'a deja demande : on devient amis tout de suite)
create or replace function friend_request(uid uuid) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  if uid=me then raise exception 'C''est toi !'; end if;
  if not exists(select 1 from profiles where id=uid) then raise exception 'Joueur introuvable'; end if;
  if exists(select 1 from friends where a=uid and b=me) then
    update friends set ok=true where a=uid and b=me;
  elsif not exists(select 1 from friends where a=me and b=uid) then
    if (select count(*) from friends where a=me and not ok) >= 50 then raise exception 'Trop de demandes en attente'; end if;
    insert into friends(a,b) values(me,uid);
  end if;
  return my_friends();
end $$;

-- Accepter (ok=true) ou refuser (ok=false) une demande recue
create or replace function friend_answer(uid uuid, ok_ boolean) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  if ok_ then update friends set ok=true where a=uid and b=me;
  else delete from friends where a=uid and b=me and not ok; end if;
  return my_friends();
end $$;

-- Retirer un ami, ou annuler une demande envoyee
create or replace function friend_remove(uid uuid) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  delete from friends where (a=me and b=uid) or (a=uid and b=me);
  return my_friends();
end $$;

-- Profil d'un joueur. Collection (n -> quantite) et envies seulement pour soi et ses amis.
create or replace function player_profile(uid uuid) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid(); p profiles; see boolean; rel text;
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  select * into p from profiles where id=uid;
  if p.id is null then raise exception 'Joueur introuvable'; end if;
  see := uid=me or are_friends(me,uid);
  rel := case when uid=me then 'moi' when see then 'ami'
              when exists(select 1 from friends where a=me and b=uid) then 'envoyee'
              when exists(select 1 from friends where a=uid and b=me) then 'recue' else '' end;
  return jsonb_build_object('id',p.id,'name',p.name,'rel',rel,'see',see,
    'since',(select created_at from auth.users where id=uid),
    'boosters',p.boosters,'renown',renown(uid),
    'uniq',(select count(*) from inv where user_id=uid and qty>0),
    'friends',(select count(*) from friends where ok and (a=uid or b=uid)),
    'by_r',coalesce((select jsonb_object_agg(r,k) from (select c.r,count(*) k from inv i join cards c on c.n=i.n where i.user_id=uid and i.qty>0 group by c.r) x),'{}'::jsonb),
    -- vitrine : ses 8 plus belles cartes (rarete puis numero)
    'top',coalesce((select jsonb_agg(n) from (select i.n from inv i join cards c on c.n=i.n where i.user_id=uid and i.qty>0
        order by position(c.r in 'MLERUC'), i.n limit 8) x),'[]'::jsonb),
    'inv',case when see then coalesce((select jsonb_object_agg(n::text,qty) from inv where user_id=uid and qty>0),'{}'::jsonb) end,
    'wishes',case when see then coalesce((select jsonb_agg(n order by created_at) from wishes where user_id=uid),'[]'::jsonb) end);
end $$;

revoke all on function are_friends(uuid,uuid), renown(uuid), player_card(uuid) from public, anon, authenticated;
revoke all on function find_players(text), my_friends(), friend_request(uuid), friend_answer(uuid,boolean), friend_remove(uuid), player_profile(uuid) from public;
grant execute on function find_players(text), my_friends(), friend_request(uuid), friend_answer(uuid,boolean), friend_remove(uuid), player_profile(uuid) to authenticated;
