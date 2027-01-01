-- CASTING : recyclage « seulement un nombre de cartes », rareté par rareté (comme Kyara 3.0).
-- A lancer APRES 15_recyclage.sql. Peut etre relance sans risque.
-- counts = {"C":12,"R":3,...} : combien de doublons partent dans chaque rarete.
-- Tu gardes toujours 1 exemplaire. Les cartes qui ont le plus d'exemplaires partent d'abord
-- (le 5e exemplaire d'une carte avant le 2e d'une autre), puis les plus grands numeros.

create or replace function recycle_counts(counts jsonb) returns jsonb language plpgsql security definer set search_path=public as $$
declare uid uuid := auth.uid(); n int := 0; gain int := 0;
begin
  if uid is null then raise exception 'Connecte-toi'; end if;
  if counts is null or jsonb_typeof(counts) <> 'object' then raise exception 'Choisis combien de cartes recycler'; end if;
  perform 1 from profiles where id=uid for update;
  with want as (
    select key::text r, greatest(0, least(100000, (value #>> '{}')::int)) k
      from jsonb_each(counts) where key in ('C','U','R','E','L','M')),
  copies as (   -- un rang par exemplaire en trop : j = 2e, 3e... exemplaire
    select i.n, c.r, j, row_number() over (partition by c.r order by j desc, i.n desc) rk
      from inv i join cards c on c.n=i.n cross join lateral generate_series(2, i.qty) j
     where i.user_id=uid and i.qty>1 and c.r in (select r from want)),
  pick as (select p.n, p.r, count(*)::int k from copies p join want w on w.r=p.r where p.rk <= w.k group by p.n, p.r),
  upd as (update inv i set qty=i.qty-p.k from pick p where i.user_id=uid and i.n=p.n returning p.k, p.r)
  select coalesce(sum(k),0), coalesce(sum(k * case r when 'C' then 1 when 'U' then 1 when 'R' then 3 when 'E' then 10 when 'L' then 40 when 'M' then 150 else 0 end),0)
    into n, gain from upd;
  if n = 0 then raise exception 'Aucun doublon à recycler'; end if;
  update profiles set popcorns=popcorns+gain where id=uid;
  return jsonb_build_object('n',n,'gain',gain,'state',my_state());
end $$;

revoke all on function recycle_counts(jsonb) from public;
grant execute on function recycle_counts(jsonb) to authenticated;
