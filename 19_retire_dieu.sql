-- Retire Dieu du jeu : Preacher (7018), The Simpsons (9298), Miracle Workers (10500).
-- Les numeros des autres cartes ne changent pas. Peut etre relance sans risque.
delete from wishes where n in (7018,9298,10500);
delete from inv where n in (7018,9298,10500);
delete from cards where n in (7018,9298,10500);
