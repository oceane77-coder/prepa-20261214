-- SQLite schema for Coopérative de livraison à moto (Antananarivo)
-- Technique: PHP Flight MVC - SQLite

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS tournee;
DROP TABLE IF EXISTS panne;
DROP TABLE IF EXISTS parametre_salaire;
DROP TABLE IF EXISTS moto_versement_min;
DROP TABLE IF EXISTS trajet;
DROP TABLE IF EXISTS zone_livraison;
DROP TABLE IF EXISTS depot;
DROP TABLE IF EXISTS livreur;
DROP TABLE IF EXISTS moto;

-- =========================
-- Tables de référence
-- =========================
CREATE TABLE moto (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    marque TEXT NOT NULL,
    immatriculation TEXT NOT NULL UNIQUE
);

CREATE TABLE livreur (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL,
    prenom TEXT NOT NULL
);

CREATE TABLE depot (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL UNIQUE
);

CREATE TABLE zone_livraison (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL UNIQUE
);

-- Distance connue à l'avance selon dépôt de départ et zone de livraison
CREATE TABLE trajet (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    depot_id INTEGER NOT NULL,
    zone_id INTEGER NOT NULL,
    distance_km REAL NOT NULL CHECK (distance_km > 0),
    UNIQUE (depot_id, zone_id),
    FOREIGN KEY (depot_id) REFERENCES depot(id),
    FOREIGN KEY (zone_id) REFERENCES zone_livraison(id)
);

-- Versement minimum par moto (montant journalier de référence)
CREATE TABLE moto_versement_min (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id INTEGER NOT NULL,
    montant_min REAL NOT NULL CHECK (montant_min >= 0),
    date_debut TEXT NOT NULL, -- YYYY-MM-DD
    date_fin TEXT,            -- NULL = toujours actif
    FOREIGN KEY (moto_id) REFERENCES moto(id)
);

-- Paramètres de salaire historisés (les anciens salaires restent corrects)
CREATE TABLE parametre_salaire (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    taux_superieur REAL NOT NULL CHECK (taux_superieur >= 0), -- ex: 25 pour 25%
    taux_inferieur REAL NOT NULL CHECK (taux_inferieur >= 0), -- ex: 8 pour 8%
    date_application TEXT NOT NULL UNIQUE -- YYYY-MM-DD, applicable à partir de cette date
);

-- =========================
-- Tournées
-- =========================
-- Une tournée = départ dépôt A vers zone B (aller) puis retour au dépôt.
-- Un livreur peut changer de moto d'un jour à l'autre, mais pas en cours de tournée.
CREATE TABLE tournee (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id INTEGER NOT NULL,
    livreur_id INTEGER NOT NULL,
    trajet_id INTEGER NOT NULL,
    date_debut TEXT NOT NULL, -- YYYY-MM-DD HH:MM:SS
    date_fin TEXT NOT NULL,   -- YYYY-MM-DD HH:MM:SS
    recette REAL NOT NULL CHECK (recette >= 0),
    carburant REAL NOT NULL CHECK (carburant >= 0),
    CHECK (datetime(date_fin) > datetime(date_debut)),
    FOREIGN KEY (moto_id) REFERENCES moto(id),
    FOREIGN KEY (livreur_id) REFERENCES livreur(id),
    FOREIGN KEY (trajet_id) REFERENCES trajet(id)
);

CREATE INDEX idx_tournee_date_debut ON tournee(date_debut);
CREATE INDEX idx_tournee_moto_date ON tournee(moto_id, date_debut);
CREATE INDEX idx_tournee_livreur_date ON tournee(livreur_id, date_debut);

-- =========================
-- Pannes
-- =========================
CREATE TABLE panne (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id INTEGER NOT NULL,
    date_debut TEXT NOT NULL, -- YYYY-MM-DD
    date_fin TEXT NOT NULL,   -- YYYY-MM-DD (incluse)
    motif TEXT,
    CHECK (date(date_fin) >= date(date_debut)),
    FOREIGN KEY (moto_id) REFERENCES moto(id)
);

CREATE INDEX idx_panne_moto_dates ON panne(moto_id, date_debut, date_fin);

-- =========================
-- Vues utiles
-- =========================

-- Vue détaillée des tournées
DROP VIEW IF EXISTS v_tournee_detail;
CREATE VIEW v_tournee_detail AS
SELECT
    t.id AS tournee_id,
    date(t.date_debut) AS jour,
    t.date_debut,
    t.date_fin,
    t.moto_id,
    m.marque AS moto_marque,
    m.immatriculation,
    t.livreur_id,
    l.nom AS livreur_nom,
    l.prenom AS livreur_prenom,
    t.trajet_id,
    d.nom AS depot_depart,
    z.nom AS zone_livraison,
    tr.distance_km,
    t.recette,
    t.carburant,
    (t.recette - t.carburant) AS benefice
FROM tournee t
JOIN moto m ON m.id = t.moto_id
JOIN livreur l ON l.id = t.livreur_id
JOIN trajet tr ON tr.id = t.trajet_id
JOIN depot d ON d.id = tr.depot_id
JOIN zone_livraison z ON z.id = tr.zone_id;

-- Vue: versement journalier par moto (total recettes de la moto pour la journée)
DROP VIEW IF EXISTS v_versement_journalier_moto;
CREATE VIEW v_versement_journalier_moto AS
SELECT
    date(t.date_debut) AS jour,
    t.moto_id,
    SUM(t.recette) AS versement_jour
FROM tournee t
GROUP BY date(t.date_debut), t.moto_id;
