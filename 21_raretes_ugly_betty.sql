-- Ugly Betty : nouvelles raretés des 15 cartes (Betty Mythique, Wilhelmina et Daniel Légendaires...).
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque).
update cards set r='M' where n=1126;
update cards set r='L' where n in (8840,1989);
update cards set r='E' where n in (7655,3013,5066,6677,4330,7216);
update cards set r='R' where n in (6086,9082,8259,8579,9479);
update cards set r='U' where n=9299;
