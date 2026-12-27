-- Retire 6 candidats de tele-realite ranges par erreur dans la serie "Des" :
-- Julien (10297), Solene (10357), Marwa (10501), Tressia (10759), Aurelie (10768), Gaelle (10771).
-- Les numeros des autres cartes ne changent pas. Peut etre relance sans risque.
delete from wishes where n in (10297,10357,10501,10759,10768,10771);
delete from inv where n in (10297,10357,10501,10759,10768,10771);
delete from cards where n in (10297,10357,10501,10759,10768,10771);
