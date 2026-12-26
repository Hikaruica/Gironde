# Exposition au risque d'inondation en Gironde

Analyse spatiale avec PostgreSQL/PostGIS et QGIS, à partir de données publiques (IGN, Géorisques, INSEE, Copernicus).

> Projet en cours de réalisation (décembre 2026 – janvier 2027).

## En une phrase

<!-- À écrire toi-même à la fin, quand tu as les résultats. Exemple de forme, avec tes vrais chiffres -->
<!-- « Dans trois communes de la métropole bordelaise, X % des bâtiments et N établissements sensibles se trouvent en zone inondable. » -->

## Contexte

<!-- À écrire toi-même en 3 ou 4 phrases. Pourquoi est-ce important de connaître les bâtiments exposés au risque d'inondation ? Qui a besoin de cette information (commune, préfecture, assureurs, habitants) ? -->

## Question

Quelle part des bâtiments, quels établissements sensibles et combien d'habitants se trouvent en zone inondable dans trois communes de Gironde, Bordeaux, Pauillac et Pessac ? Ces zones sont-elles plutôt végétalisées ou imperméabilisées ?

## Zone d'étude

| Commune | Code INSEE |
| --- | --- |
| Bordeaux | 33063 |
| Pauillac | 33314 |
| Pessac | 33318 |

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
