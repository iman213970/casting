-- 24_ouvrir_n.sql : deux changements dans open_boosters pour l'ouverture
--  1) ouvrir d'un coup n'importe quel nombre de boosters de 1 à 10 (avant : seulement 1, 5 ou 10).
--     Sert au bouton « ×N », par exemple ×7 quand il reste 7 boosters gratuits.
--  2) en gratuit, s'il manque des boosters (ex. 7 gratuits et ×10), les manquants sont payés en
--     Popcorns au prix normal du booster, comme sur Kyara. Le site demande d'abord une confirmation.
-- Ne recopie pas la fonction : on lit open_boosters telle qu'elle est dans la base et on change
-- seulement ces lignes. Peut être relancé sans risque.
do $$
declare d text; n int := 0;
begin
  select pg_get_functiondef('public.open_boosters(text,text,integer)'::regprocedure) into d;

  if position('if qty not in (1,5,10) then' in d) > 0 then
    d := replace(d, 'if qty not in (1,5,10) then', 'if qty < 1 or qty > 10 then'); n := n+1;
  elsif position('if qty < 1 or qty > 10 then' in d) = 0 then
    raise exception 'Ligne de quantité introuvable dans open_boosters : rien n''a été changé';
  end if;

  if position('raise exception ''Pas assez de boosters gratuits''; end if;' in d) > 0 then
    d := replace(d,
      'if p.free_stock + p.bonus_stock < qty then raise exception ''Pas assez de boosters gratuits''; end if;',
      'if p.free_stock + p.bonus_stock < 1 then raise exception ''Pas assez de boosters gratuits''; end if;
    if p.free_stock + p.bonus_stock < qty then
      price := (case when genre is null then cfg(''price'') else cfg(''gprice'') end) * (qty - p.free_stock - p.bonus_stock);
      if p.popcorns < price then raise exception ''Pas assez de Popcorns pour les boosters qui manquent''; end if;
      update profiles set popcorns=popcorns-price where id=p.id;
    end if;');
    d := replace(d, 'bonus_stock=bonus_stock-(qty-use_free),', 'bonus_stock=greatest(0,bonus_stock-(qty-use_free)),');
    n := n+1;
  elsif position('boosters qui manquent' in d) = 0 then
    raise exception 'Partie « gratuit » introuvable dans open_boosters : rien n''a été changé';
  end if;

  if n > 0 then execute d; raise notice 'open_boosters mis à jour (% changement(s))', n;
  else raise notice 'Déjà fait : rien à changer'; end if;
end $$;
