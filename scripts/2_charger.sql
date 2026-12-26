-- Étape 2 : construit les quatre tables du projet à partir des tables brutes
-- que 2_charger.ps1 vient d'importer dans le schéma "brut".
-- Tout est rangé en Lambert-93 (EPSG:2154), dont l'unité est le mètre.
-- :'insee' est remplacé par la liste des codes de parametres.ps1, par exemple '33063,33314,33318'.

BEGIN;

DROP TABLE IF EXISTS batiment, zone_inondable, catnat, commune;

-- 1. Les communes, une ligne chacune
CREATE TABLE commune (
    code_insee text PRIMARY KEY,
    nom        text NOT NULL,
    geom       geometry(MultiPolygon, 2154) NOT NULL
);
INSERT INTO commune
SELECT DISTINCT ON (code_insee) code_insee, nom_com,
       ST_Multi(ST_CollectionExtract(ST_MakeValid(ST_Transform(ST_Force2D(geom), 2154)), 3))
FROM brut.commune
WHERE code_insee = ANY (string_to_array(:'insee', ','));

-- 2. Les arrêtés de catastrophe naturelle, tous risques confondus
CREATE TABLE catnat (
    id                     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code_insee             text NOT NULL REFERENCES commune,
    code_national          text NOT NULL,
    risque                 text NOT NULL,
    est_inondation         boolean NOT NULL,
    date_debut             date,
    date_fin               date,
    date_arrete            date,
    date_journal_officiel  date
);
INSERT INTO catnat (code_insee, code_national, risque, est_inondation, date_debut, date_fin, date_arrete, date_journal_officiel)
SELECT code_insee, code_national, risque, risque ILIKE '%inondation%',
       to_date(NULLIF(date_debut, ''), 'DD/MM/YYYY'), to_date(NULLIF(date_fin, ''), 'DD/MM/YYYY'),
       to_date(NULLIF(date_arrete, ''), 'DD/MM/YYYY'), to_date(NULLIF(date_jo, ''), 'DD/MM/YYYY')
FROM brut.catnat
WHERE code_insee = ANY (string_to_array(:'insee', ','));

-- 3. Les zones inondables, découpées à la limite de chaque commune
CREATE TABLE zone_inondable (
    id               integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code_insee       text NOT NULL REFERENCES commune,
    source           text NOT NULL,   -- TRI ou PPRI
    alea             text NOT NULL,
    scenario         text,            -- renseigné pour le TRI seulement
    nom              text,
    date_approbation date,            -- renseignée pour le PPRI seulement
    geom             geometry(MultiPolygon, 2154) NOT NULL
);
-- Les PPRI des communes voisines débordent un peu sur chaque commune. Pour chaque commune, on ne garde
-- que ceux qui couvrent au moins 5 % de la surface de PPRI présente dans la commune.
CREATE TEMP TABLE ppri_de_la_commune AS
WITH surfaces AS (
    SELECT c.code_insee, p.id_gaspar,
           sum(ST_Area(ST_Intersection(ST_MakeValid(ST_Transform(ST_Force2D(p.geom), 2154)), c.geom))) AS surface
    FROM brut.ppri p
    JOIN commune c ON c.code_insee = p.insee AND ST_Intersects(ST_Transform(p.geom, 2154), c.geom)
    GROUP BY c.code_insee, p.id_gaspar
)
SELECT s.code_insee, s.id_gaspar
FROM surfaces s
WHERE s.surface >= 0.05 * (SELECT sum(t.surface) FROM surfaces t WHERE t.code_insee = s.code_insee);

INSERT INTO zone_inondable (code_insee, source, alea, scenario, nom, date_approbation, geom)
SELECT code_insee, source, alea, scenario, nom, date_approbation, geom
FROM (
    SELECT c.code_insee, z.source, z.alea, z.scenario, z.nom, z.date_approbation,
           ST_Multi(ST_CollectionExtract(ST_Intersection(
               ST_MakeValid(ST_Transform(ST_Force2D(z.geom), 2154)), c.geom), 3)) AS geom
    FROM (
        SELECT insee, 'TRI' AS source,
               CASE substr(couche, 1, 2)
                    WHEN '01' THEN 'Débordement de cours d''eau'
                    WHEN '02' THEN 'Ruissellement'
                    WHEN '03' THEN 'Submersion marine' END AS alea,
               CASE substr(couche, 6)
                    WHEN 'FOR' THEN 'Fréquent'
                    WHEN 'MOY' THEN 'Moyen'
                    WHEN 'MCC' THEN 'Moyen avec changement climatique'
                    WHEN 'FAI' THEN 'Rare' END AS scenario,
               'TRI' AS nom, NULL::date AS date_approbation, geom
        FROM brut.tri
        UNION ALL
        SELECT p.insee, 'PPRI', 'Inondation', NULL, p.lib_ppr, to_date(NULLIF(p.dat_approbation, ''), 'DD/MM/YYYY'), p.geom
        FROM brut.ppri p
        JOIN ppri_de_la_commune k ON k.code_insee = p.insee AND k.id_gaspar = p.id_gaspar
    ) z
    JOIN commune c ON c.code_insee = z.insee   -- chaque commune ne garde que ses propres téléchargements
) d
WHERE NOT ST_IsEmpty(geom) AND ST_Area(geom) > 1;   -- écarte les miettes de moins d'1 m² nées du découpage

-- 4. Les bâtiments. Les rectangles de téléchargement de deux communes voisines se recouvrent,
-- donc un même bâtiment peut avoir été importé deux fois : DISTINCT ON n'en garde qu'un.
CREATE TABLE batiment (
    cleabs              text PRIMARY KEY,   -- identifiant de l'IGN
    code_insee          text NOT NULL REFERENCES commune,
    nature              text,
    usage_principal     text,
    etat                text,
    hauteur             double precision,
    nombre_d_etages     integer,
    nombre_de_logements integer,
    date_d_apparition   date,
    geom                geometry(MultiPolygon, 2154) NOT NULL
);
INSERT INTO batiment
SELECT DISTINCT ON (b.cleabs)
       b.cleabs, c.code_insee, b.nature, b.usage_1, b.etat_de_l_objet, b.hauteur, b.nombre_d_etages, b.nombre_de_logements,
       b.date_d_apparition::date, ST_Multi(ST_CollectionExtract(ST_MakeValid(ST_Force2D(b.geom)), 3))
FROM brut.batiment b
JOIN commune c ON ST_Intersects(b.geom, c.geom)
              -- un bâtiment à cheval sur deux communes va à celle qui contient son centre
              AND ST_Contains(c.geom, ST_PointOnSurface(b.geom))
ORDER BY b.cleabs;

-- Les index, qui évitent de comparer chaque bâtiment à chaque zone
CREATE INDEX ON zone_inondable USING gist (geom);
CREATE INDEX ON batiment USING gist (geom);
CREATE INDEX ON batiment (code_insee);

DROP SCHEMA brut CASCADE;
COMMIT;

ANALYZE;
