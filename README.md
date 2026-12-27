# Exposition au risque d'inondation en Gironde

Analyse spatiale avec PostgreSQL/PostGIS et QGIS, à partir de données publiques (IGN, Géorisques, INSEE, Copernicus).

> Projet en cours de réalisation (décembre 2026 – janvier 2027). Les données seront chargées le 29 décembre, Géorisques étant fermé pendant les fêtes.

## En une phrase

<!-- À écrire toi-même à la fin, quand tu as les résultats. Exemple de forme, avec tes vrais chiffres -->
<!-- « Dans trois communes de Gironde, X % des bâtiments et N établissements sensibles se trouvent en zone inondable. » -->

## Contexte

L'inondation est le risque naturel le plus répandu en France. En Gironde, il prend deux formes, les crues de la Garonne et de la Dordogne renforcées par la marée, et la submersion marine le long de l'estuaire, comme lors de la tempête Xynthia en février 2010.

Pour limiter les dégâts, l'État délimite des zones inondables. Le **PPRI** (plan de prévention du risque inondation) est un document réglementaire qui fixe ce qu'on a le droit de construire dans ces zones. Le **TRI** (territoire à risque important d'inondation) cartographie plusieurs scénarios de crue, du plus fréquent au plus rare.

Savoir combien de bâtiments, quels établissements et combien d'habitants se trouvent dans ces zones sert à préparer la gestion de crise (évacuation, plan communal de sauvegarde), à orienter l'urbanisme et à mesurer l'exposition des assurés.

## Question

Quelle part des bâtiments, quels établissements sensibles et combien d'habitants se trouvent en zone inondable dans trois communes de Gironde, Bordeaux, Pauillac et Pessac ? Ces zones sont-elles plutôt végétalisées ou imperméabilisées ?

## Zone d'étude

Les trois communes ont été choisies pour comparer trois situations différentes face au risque.

| Commune | Code INSEE | Pourquoi elle |
| --- | --- | --- |
| Bordeaux | 33063 | grande ville dense, traversée par la Garonne, avec de nombreux bâtiments en zone inondable |
| Pauillac | 33314 | commune viticole du Médoc au bord de l'estuaire, exposée aux crues et à la submersion marine |
| Pessac | 33318 | commune de l'agglomération située à l'intérieur des terres, loin du fleuve, qui sert de point de comparaison |

L'hypothèse de départ est que l'exposition dépend surtout de la distance au fleuve et à l'estuaire, plus que de la taille de la commune. La présence d'un PPRI à Pessac reste à vérifier au moment du téléchargement des données. Si la commune n'en a pas, elle sera remplacée par une autre commune de l'intérieur.

## Données

| Donnée | Contenu | Source |
| --- | --- | --- |
| Contour des communes | limites administratives | [API Carto de l'IGN](https://apicarto.ign.fr) |
| Zones inondables | zones du TRI et périmètre du PPRI | [Géorisques](https://www.georisques.gouv.fr) (service WFS) |
| Bâtiments | BD TOPO | [Géoplateforme de l'IGN](https://data.geopf.fr) (service WFS) |
| Arrêtés de catastrophe naturelle | reconnaissances CatNat | [API Géorisques](https://www.georisques.gouv.fr/doc-api) |
| Équipements | écoles, crèches, santé, maisons de retraite | Base permanente des équipements (BPE), INSEE |
| Population | carreaux de 200 m | Données carroyées Filosofi, INSEE |
| Image satellite | Sentinel-2, 10 m | [Copernicus Browser](https://browser.dataspace.copernicus.eu) |

Les fichiers de données ne sont pas inclus dans le dépôt. Le dossier [`donnees`](donnees/) explique comment les obtenir.

## Méthode

1. Télécharger et charger les données dans une base PostgreSQL/PostGIS (scripts PowerShell et ogr2ogr).
2. Tout convertir en Lambert-93 (EPSG 2154) et découper à la limite des communes.
3. Croiser les bâtiments et les zones inondables avec `ST_Intersects`, en comptant chaque bâtiment une seule fois.
4. Repérer les établissements sensibles et estimer la population en zone inondable.
5. Calculer l'indice de végétation NDVI à partir d'une image Sentinel-2 et mesurer la part végétalisée des zones inondables.
6. Mettre en forme les résultats dans QGIS (cartes) et dans des tableaux.

Le détail de chaque étape est dans [`docs/methode.md`](docs/methode.md).

## Résultats

<!-- À remplir au fur et à mesure -->

| Commune | Bâtiments | En zone PPRI | Part exposée |
| --- | --- | --- | --- |
| Bordeaux | | | |
| Pauillac | | | |
| Pessac | | | |

## Cartes

<!-- Ajouter ici les images du dossier images/, par exemple ![Carte](images/carte_bordeaux.png) -->

## Limites

<!-- À écrire à la fin. Pistes. Les zones du PPRI et du TRI ne mesurent pas la même chose. La population par carreau est une estimation. L'image satellite date d'un seul jour. -->

## Reproduire le projet

Il faut PostgreSQL avec PostGIS, et QGIS (pour l'outil ogr2ogr).

1. Indiquer les codes INSEE voulus dans `parametres.ps1`.
2. Lancer `scripts/1_telecharger.ps1`, puis `scripts/2_charger.ps1`.
3. Exécuter les requêtes du dossier [`sql`](sql/) dans l'ordre de leur numéro.

## Structure du dépôt

```
inondations-gironde-postgis/
├── README.md        présentation du projet
├── parametres.ps1   les communes étudiées et le nom de la base
├── docs/            méthode détaillée
├── sql/             requêtes d'analyse, numérotées dans l'ordre
├── scripts/         téléchargement et chargement des données
├── donnees/         vide sur GitHub (voir son README)
└── images/          cartes et captures
```

## Auteure

Lou-Leila Moll, étudiante en Master 1 géomatique.
