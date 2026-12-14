

PRAGMA foreign_keys = ON;

//1.a
SELECT
    date(t.date_debut)                         AS jour,
    m.id                                       AS moto_id,
    m.marque                                   AS moto,
    m.immatriculation,
    l.id                                       AS livreur_id,
    l.nom || ' ' || l.prenom                   AS livreur,
    SUM(tr.distance_km)                        AS kilometres_effectues,   -- 1.a
    SUM(t.recette)                             AS montant_recette,        -- 1.b
    SUM(t.carburant)                           AS montant_carburant       -- 1.c
FROM tournee t
JOIN moto m    ON m.id = t.moto_id
JOIN livreur l ON l.id = t.livreur_id
JOIN trajet tr ON tr.id = t.trajet_id
GROUP BY date(t.date_debut), m.id, m.marque, m.immatriculation, l.id, l.nom, l.prenom
ORDER BY jour, moto, livreur;

//1.b
SELECT
    m.id                     AS moto_id,
    m.marque                 AS moto,
    m.immatriculation,
    SUM(t.recette)           AS total_recette,
    SUM(t.carburant)         AS total_carburant,
    SUM(t.recette - t.carburant) AS total_benefice
FROM tournee t
JOIN moto m ON m.id = t.moto_id
GROUP BY m.id, m.marque, m.immatriculation
ORDER BY total_benefice DESC;

//1.c
SELECT
    date(t.date_debut)               AS jour,
    SUM(t.recette)                   AS total_recette,
    SUM(t.carburant)                 AS total_carburant,
    SUM(t.recette - t.carburant)     AS total_benefice
FROM tournee t
GROUP BY date(t.date_debut)
ORDER BY jour;

//2
WITH benefice_par_tournee AS (
    SELECT
        t.id                                 AS tournee_id,
        date(t.date_debut)                   AS jour,
        t.date_debut,
        t.date_fin,
        m.marque                             AS moto,
        m.immatriculation,
        l.nom || ' ' || l.prenom             AS livreur,
        d.nom                                AS depot_depart,
        z.nom                                AS zone_livraison,
        tr.distance_km,
        t.recette,
        t.carburant,
        (t.recette - t.carburant)            AS benefice
    FROM tournee t
    JOIN moto m          ON m.id = t.moto_id
    JOIN livreur l       ON l.id = t.livreur_id
    JOIN trajet tr       ON tr.id = t.trajet_id
    JOIN depot d         ON d.id = tr.depot_id
    JOIN zone_livraison z ON z.id = tr.zone_id
)


//3
SELECT b.*
FROM benefice_par_tournee b
WHERE b.benefice = (
    SELECT MAX(b2.benefice)
    FROM benefice_par_tournee b2
    WHERE b2.jour = b.jour
)
ORDER BY b.jour, b.benefice DESC;

