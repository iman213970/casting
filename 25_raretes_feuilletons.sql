-- Coronation Street et Days of Our Lives : nouvelles raretés validées par iman (aucune Mythique en plus).
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque).
update cards set r='L' where n in (8963,10304);
update cards set r='E' where n in (6663,8613,10528,10534,10808,10817);
update cards set r='R' where n in (9781,10153,10649,10801,10811);
update cards set r='U' where n in (9516,10099,10440,10636,10748,10816);
