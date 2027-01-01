-- CASTING : un profil qui te ressemble (d'apres Kyara 3.0).
--  * photo de profil : n'importe quelle carte que tu possedes (avatar_n)
--  * banniere : un album (serie) que tu as termine (banner) ; le site ne propose que tes albums complets
--  * tes univers : jusqu'a 6 series montrees sur ton profil, dans l'ordre choisi (shows)
-- A lancer APRES 16_amis_profil.sql. Peut etre relance sans risque.

alter table profiles add column if not exists avatar_n int;
alter table profiles add column if not exists banner text;
alter table profiles add column if not exists shows text[];

create or replace function my_look() returns jsonb language sql stable security definer set search_path=public as $$
  select jsonb_build_object('avatar',avatar_n,'banner',banner,'shows',to_jsonb(coalesce(shows,'{}'))) from profiles where id=auth.uid() $$;

drop function if exists set_look(int,text,text[]);
-- avatar : null = la lettre ; banner : null = aucune ; shows : liste vide = automatique
create or replace function set_look(p_avatar int, p_banner text, p_shows text[]) returns jsonb language plpgsql security definer set search_path=public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connecte-toi'; end if;
  if p_avatar is not null and not exists(select 1 from inv where user_id=me and n=p_avatar and qty>0) then
    raise exception 'Tu dois avoir cette carte pour la mettre en photo'; end if;
  if p_banner is not null and length(p_banner) > 120 then raise exception 'Nom de série trop long'; end if;
  if p_shows is not null and (cardinality(p_shows) > 6 or exists(select 1 from unnest(p_shows) x where length(x) > 120)) then
    raise exception '6 univers au plus'; end if;
  update profiles set avatar_n=p_avatar, banner=nullif(trim(p_banner),''), shows=coalesce(p_shows,'{}') where id=me;
  return my_look();
end $$;

-- petite fiche d'un joueur (pour les listes)
create or replace function player_card(uid uuid) returns jsonb language sql security definer set search_path=public stable as $$
  select jsonb_build_object('id',p.id,'name',p.name,
    'uniq',(select count(*) from inv where user_id=p.id and qty>0),
    'renown',renown(p.id),'avatar',p.avatar_n)
  from profiles p where p.id=uid $$;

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
    'banner',p.banner,'avatar',p.avatar_n,'shows',to_jsonb(coalesce(p.shows,'{}')),
    'uniq',(select count(*) from inv where user_id=uid and qty>0),
    'friends',(select count(*) from friends where ok and (a=uid or b=uid)),
    'by_r',coalesce((select jsonb_object_agg(r,k) from (select c.r,count(*) k from inv i join cards c on c.n=i.n where i.user_id=uid and i.qty>0 group by c.r) x),'{}'::jsonb),
    -- vitrine : ses 8 plus belles cartes (rarete puis numero)
    'top',coalesce((select jsonb_agg(n) from (select i.n from inv i join cards c on c.n=i.n where i.user_id=uid and i.qty>0
        order by position(c.r in 'MLERUC'), i.n limit 8) x),'[]'::jsonb),
    'inv',case when see then coalesce((select jsonb_object_agg(n::text,qty) from inv where user_id=uid and qty>0),'{}'::jsonb) end,
    'wishes',case when see then coalesce((select jsonb_agg(n order by created_at) from wishes where user_id=uid),'[]'::jsonb) end);
end $$;

revoke all on function player_card(uuid) from public, anon, authenticated;
revoke all on function my_look(), set_look(int,text,text[]), player_profile(uuid) from public;
grant execute on function my_look(), set_look(int,text,text[]), player_profile(uuid) to authenticated;
