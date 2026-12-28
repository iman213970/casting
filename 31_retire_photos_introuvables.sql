-- Retire pour l'instant 2 cartes dont la photo est introuvable (demande d'iman, 28/12/2026).
-- 3812 Abildgård (Kastanjemanden, R) et 4508 Good Buddy (Poker Face, R). Personne ne les possede.
-- Donnees gardees pour les remettre plus tard. Ne pas reutiliser ces numeros.
delete from wishes where n in (3812,4508);
delete from inv where n in (3812,4508);
delete from cards where n in (3812,4508);
