-- Gravity Falls : ajout de 28 persos. Grunkle Stan et Soos passent Légendaires, Wendy Épique.
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque).
insert into cards(n,r,g) values
(10920,'M','{"Adventure","Mystery","Supernatural"}'),
(10921,'L','{"Adventure","Mystery","Supernatural"}'),
(10922,'R','{"Adventure","Mystery","Supernatural"}'),
(10923,'E','{"Adventure","Mystery","Supernatural"}'),
(10924,'L','{"Adventure","Mystery","Supernatural"}'),
(10925,'R','{"Adventure","Mystery","Supernatural"}'),
(10926,'R','{"Adventure","Mystery","Supernatural"}'),
(10927,'R','{"Adventure","Mystery","Supernatural"}'),
(10928,'U','{"Adventure","Mystery","Supernatural"}'),
(10929,'U','{"Adventure","Mystery","Supernatural"}'),
(10930,'U','{"Adventure","Mystery","Supernatural"}'),
(10931,'U','{"Adventure","Mystery","Supernatural"}'),
(10932,'U','{"Adventure","Mystery","Supernatural"}'),
(10933,'U','{"Adventure","Mystery","Supernatural"}'),
(10934,'U','{"Adventure","Mystery","Supernatural"}'),
(10935,'U','{"Adventure","Mystery","Supernatural"}'),
(10936,'U','{"Adventure","Mystery","Supernatural"}'),
(10937,'U','{"Adventure","Mystery","Supernatural"}'),
(10938,'U','{"Adventure","Mystery","Supernatural"}'),
(10939,'C','{"Adventure","Mystery","Supernatural"}'),
(10940,'C','{"Adventure","Mystery","Supernatural"}'),
(10941,'C','{"Adventure","Mystery","Supernatural"}'),
(10942,'C','{"Adventure","Mystery","Supernatural"}'),
(10943,'C','{"Adventure","Mystery","Supernatural"}'),
(10944,'C','{"Adventure","Mystery","Supernatural"}'),
(10945,'C','{"Adventure","Mystery","Supernatural"}'),
(10946,'C','{"Adventure","Mystery","Supernatural"}'),
(10947,'C','{"Adventure","Mystery","Supernatural"}')
on conflict(n) do update set r=excluded.r;
update cards set r='L' where n in (1336,2215);
update cards set r='E' where n=3085;
