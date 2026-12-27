-- Retire les 8 persos de l'anime japonais Liar Game, ranges par erreur dans la serie anglaise "Liar" :
-- Kanzaki Nao (2197), Akiyama Shinichi (4120), Reronira (5532), Fujisawa Kazuo (7319),
-- Tanimura Mitsuo (8316), Eda Teruyuki (8913), Kikuzawa Takahiro (9389), Kitamura Hiroto (9752).
-- Les numeros des autres cartes ne changent pas. Peut etre relance sans risque.
delete from wishes where n in (2197,4120,5532,7319,8316,8913,9389,9752);
delete from inv where n in (2197,4120,5532,7319,8316,8913,9389,9752);
delete from cards where n in (2197,4120,5532,7319,8316,8913,9389,9752);
