# Scripts

| Fichier | Rôle |
| --- | --- |
| `1_telecharger.ps1` | interroge les services de l'IGN et de Géorisques, range les fichiers dans `donnees` |
| `2_charger.ps1` | importe les fichiers dans PostGIS avec ogr2ogr, puis lance `2_charger.sql` |
| `2_charger.sql` | crée les tables, convertit en Lambert-93, découpe à la limite des communes |
| `3_verifier.sql` | quatre requêtes de contrôle après le chargement |

Les réglages (codes INSEE et nom de la base) sont dans `parametres.ps1`, à la racine du dépôt. Chaque commune est téléchargée dans son propre sous-dossier de `donnees`.

Les mots de passe ne doivent jamais être publiés. Le fichier `.gitignore` les exclut.
