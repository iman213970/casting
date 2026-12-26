-- Les Simpson : nouvelles raretés validées par iman (5 Légendaires, 11 Épiques, 19 Rares, 29 Peu communes). Mythiques et Communes inchangées.
-- A coller dans Supabase > SQL Editor > Run (peut etre relance sans risque).
update cards set r='L' where n in (1839,2074,4483,4937,5687);
update cards set r='E' where n in (2815,3101,3400,3690,4238,4715,6187,6331,6606,6716,7396);
update cards set r='R' where n in (5496,6478,6834,7133,7320,7547,7611,7667,7778,7840,7887,8298,8366,8623,8700,8776,8976,8989,9001);
update cards set r='U' where n in (6939,8166,8213,8403,8446,8493,8523,8570,8597,8658,8678,8722,8739,8757,8798,8830,8841,8858,8898,8935,8956,9018,9043,9156,9171,9180,9192,9259,9625);
