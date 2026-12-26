-- Les Simpson : 15 autres persos absents (n 10952 a 10966).
-- A lancer une fois le site a jour (peut etre relance sans risque).
insert into cards(n,r,g) values
(10952,'R','{"Comedy","Family"}'),
(10953,'R','{"Comedy","Family"}'),
(10954,'R','{"Comedy","Family"}'),
(10955,'R','{"Comedy","Family"}'),
(10956,'R','{"Comedy","Family"}'),
(10957,'R','{"Comedy","Family"}'),
(10958,'U','{"Comedy","Family"}'),
(10959,'U','{"Comedy","Family"}'),
(10960,'U','{"Comedy","Family"}'),
(10961,'U','{"Comedy","Family"}'),
(10962,'U','{"Comedy","Family"}'),
(10963,'U','{"Comedy","Family"}'),
(10964,'C','{"Comedy","Family"}'),
(10965,'C','{"Comedy","Family"}'),
(10966,'C','{"Comedy","Family"}')
on conflict(n) do update set r=excluded.r;
