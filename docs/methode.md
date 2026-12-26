# Méthode détaillée

## Couche 1, les bâtiments exposés

Les bâtiments de la BD TOPO sont croisés avec les zones du PPRI. Un bâtiment est compté comme exposé s'il touche au moins une zone (`ST_Intersects`). Un bâtiment à cheval sur deux zones apparaît deux fois dans un `JOIN`, d'où l'usage de `count(DISTINCT cleabs)`.

## Couche 2, les établissements sensibles

Les équipements de la BPE (INSEE) sont des points avec des coordonnées. On garde les types qui accueillent un public fragile (enseignement, petite enfance, santé, personnes âgées), puis on les croise avec les zones inondables.

## Couche 3, la population exposée

La population vient des carreaux de 200 m de l'INSEE. On additionne la population des carreaux qui touchent une zone inondable. C'est une estimation, puisqu'un carreau peut n'être qu'en partie dans la zone.

## Couche 4, le lien avec la télédétection

1. Télécharger une image Sentinel-2 d'été sans nuages sur la zone.
2. Calculer le NDVI dans QGIS avec la calculatrice raster, (B8 − B4) / (B8 + B4).
3. Classer les pixels, végétation si le NDVI dépasse 0,3.
4. Transformer la classe végétation en polygones, puis la charger dans PostGIS.
5. Mesurer en SQL la part de chaque zone inondable couverte de végétation.

Pour aller plus loin, l'image peut être chargée directement dans PostGIS sous forme raster (`raster2pgsql`), puis analysée avec `ST_SummaryStats`.

## Choix techniques

| Choix | Raison |
| --- | --- |
| Lambert-93 (EPSG 2154) | projection officielle de la France métropolitaine, en mètres |
| Découpe à la limite des communes | comparer les communes sur la même surface |
| Requêtes numérotées | se lisent dans l'ordre et se relancent facilement |
