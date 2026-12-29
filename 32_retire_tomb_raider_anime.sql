-- Retire 6 persos du dessin anime « Tomb Raider: The Legend of Lara Croft », ranges par erreur dans « Tomb Raider » (demande d'iman, 29/12/2026).
-- 8882 Sam Nishimura, 9533 Eshu, 9969 Charles Devereaux, 10238 Abby Ortiz, 10399 Camilla Roth, 10519 Fig. Personne ne les possede.
-- Garde : 3512 Lara Croft (serie avec de vrais acteurs). Ne pas reutiliser ces numeros. Peut etre relance sans risque.
delete from wishes where n in (8882,9533,9969,10238,10399,10519);
delete from inv where n in (8882,9533,9969,10238,10399,10519);
delete from cards where n in (8882,9533,9969,10238,10399,10519);
