-- Les Simpson : ajout de Milhouse, Sideshow Bob, Edna Krabappel et Fat Tony.
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque), une fois le site a jour.
insert into cards(n,r,g) values
(10948,'L','{"Comedy","Family"}'),
(10949,'L','{"Comedy","Family"}'),
(10950,'E','{"Comedy","Family"}'),
(10951,'R','{"Comedy","Family"}')
on conflict(n) do update set r=excluded.r;
