-- Étape 3 : quelques questions posées à la base, pour la contrôler juste après le chargement.

-- La surface de chaque commune en km² (Bordeaux fait environ 49 à 50 km²)
SELECT code_insee, nom, round((ST_Area(geom) / 1e6)::numeric, 2) AS surface_km2, ST_SRID(geom) AS projection
FROM commune ORDER BY nom;

-- Combien d'arrêtés de catastrophe naturelle par commune et par type de risque ?
SELECT c.nom, k.risque, count(*) AS arretes, min(k.date_debut) AS premier, max(k.date_debut) AS dernier
FROM catnat k JOIN commune c ON c.code_insee = k.code_insee
GROUP BY c.nom, k.risque ORDER BY c.nom, arretes DESC;

-- Quelle surface est inondable, selon la commune, la source et le scénario ?
SELECT c.nom, z.source, z.alea, z.scenario, count(*) AS polygones,
       round((ST_Area(ST_Union(z.geom)) / 1e6)::numeric, 2) AS surface_km2
FROM zone_inondable z JOIN commune c ON c.code_insee = z.code_insee
GROUP BY c.nom, z.source, z.alea, z.scenario ORDER BY c.nom, z.source, z.alea, surface_km2;

-- Combien de bâtiments par commune ?
SELECT c.nom, count(*) AS batiments
FROM batiment b JOIN commune c ON c.code_insee = b.code_insee
GROUP BY c.nom ORDER BY c.nom;
