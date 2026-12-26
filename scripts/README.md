# Scripts

| Fichier | Rôle |
| --- | --- |
| `parametres.exemple.ps1` | modèle des réglages (codes INSEE, nom de la base), à copier en `parametres.ps1` |
| `1_telecharger.ps1` | interroge les services de l'IGN et de Géorisques, range les fichiers dans `donnees` |
| `2_charger.ps1` | importe les fichiers dans PostGIS avec ogr2ogr, puis lance `2_charger.sql` |
| `2_charger.sql` | crée les tables, convertit en Lambert-93, découpe à la limite des communes |

Les scripts sont à copier depuis le dossier du projet sur l'ordinateur (`Documents\bordeaux\scripts`), une fois adaptés pour charger plusieurs communes dans la même base.

Le fichier `parametres.ps1` et les mots de passe ne doivent jamais être publiés. Le fichier `.gitignore` les exclut.
