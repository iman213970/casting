-- Avatar : nouvelles raretés. Katara et Sokka Mythiques, Zuko Légendaire, Iroh Épique, Jet Rare, Cabbage Merchant Commune.
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque).
update cards set r='M' where n in (342,343);
update cards set r='L' where n=78;
update cards set r='E' where n=79;
update cards set r='R' where n=2596;
update cards set r='C' where n=5247;
