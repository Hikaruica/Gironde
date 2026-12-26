# Etape 2 : importe les fichiers de chaque commune (dossiers donnees\<code INSEE>) dans PostGIS,
# puis lance 2_charger.sql. PostgreSQL doit etre demarre (double-clic sur demarrer_base.cmd).
$pg = "$env:USERPROFILE\postgresql"
$qgis = (Get-ChildItem 'C:\Program Files' -Directory -Filter 'QGIS*' | Sort-Object Name | Select-Object -Last 1).FullName
$racine = Split-Path $PSScriptRoot
. "$racine\parametres.ps1"
$env:PGPASSFILE = "$pg\pgpass.conf"
$env:PGCLIENTENCODING = 'UTF8'
$connexion = "host=localhost user=postgres dbname=$Base"

# ogr2ogr est fourni avec QGIS, ses reglages se trouvent dans o4w_env.bat
cmd /c "call `"$qgis\bin\o4w_env.bat`" >nul 2>&1 && set" | ForEach-Object {
    if ($_ -match '^(PATH|PROJ_\w+|GDAL_\w+|OSGEO4W_ROOT)=(.*)$') { Set-Item "env:$($Matches[1])" $Matches[2] }
}

function Invoke-Sql([string[]]$arguments) {
    & "$pg\18\bin\psql.exe" -w -q -v ON_ERROR_STOP=1 -h localhost -U postgres -d $Base @arguments
    if ($LASTEXITCODE -ne 0) { throw 'Echec de psql' }
}
function Import-Couche($fichier, $table, [string[]]$options) {
    & "$qgis\bin\ogr2ogr.exe" -f PostgreSQL "PG:$connexion" $fichier -nln "brut.$table" -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=NONE -nlt GEOMETRY -forceNullable -append @options
    if ($LASTEXITCODE -ne 0) { throw "Echec de l'import de $fichier" }
}
function Test-NonVide($fichier) { Select-String -Path $fichier -Pattern '<wfs:member>' -Quiet }

# Cree la base et y active PostGIS, si ce n'est pas deja fait
$existe = & "$pg\18\bin\psql.exe" -w -tA -h localhost -U postgres -d postgres -c "SELECT 1 FROM pg_database WHERE datname = '$Base'"
if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL ne repond pas, lance demarrer_base.cmd' }
if (-not $existe) { & "$pg\18\bin\psql.exe" -w -q -h localhost -U postgres -d postgres -c "CREATE DATABASE $Base" }
Invoke-Sql '-c', 'CREATE EXTENSION IF NOT EXISTS postgis'

Invoke-Sql '-c', 'DROP SCHEMA IF EXISTS brut CASCADE', '-c', 'CREATE SCHEMA brut'

# Tables brutes communes a toutes les communes. La colonne insee dit de quel telechargement vient chaque ligne.
Invoke-Sql '-c', 'CREATE TABLE brut.tri (insee text, couche text, geom geometry)'
Invoke-Sql '-c', 'CREATE TABLE brut.ppri (insee text, id_gaspar text, lib_ppr text, dat_approbation text, geom geometry)'
Invoke-Sql '-c', 'CREATE TABLE brut.batiment (cleabs text, nature text, usage_1 text, etat_de_l_objet text, hauteur float8, nombre_d_etages int, nombre_de_logements int, date_d_apparition text, geom geometry(Geometry, 2154))'
$lignesCatnat = @()

foreach ($insee in $CodesInsee) {
    $donnees = Join-Path $racine "donnees\$insee"
    if (-not (Test-Path "$donnees\fini.txt")) { throw "La commune $insee n'est pas telechargee, lance d'abord 1_telecharger.ps1" }
    "=== Commune $insee"

    Import-Couche "$donnees\commune.geojson" 'commune' @()

    # PPRI : importe dans une table temporaire, puis copie avec le code de la commune
    if (Test-NonVide "$donnees\ppri.gml") {
        Import-Couche "$donnees\ppri.gml" 'ppri_tmp' @('-a_srs', 'EPSG:4326')
        Invoke-Sql '-c', "INSERT INTO brut.ppri SELECT '$insee', id_gaspar::text, lib_ppr::text, dat_approbation::text, geom FROM brut.ppri_tmp", '-c', 'DROP TABLE brut.ppri_tmp'
    } else { "Pas de PPRI pour $insee" }

    # TRI : on garde dans la colonne "couche" le code de l'alea et du scenario
    foreach ($f in Get-ChildItem "$donnees\tri\*.gml") {
        if (-not (Test-NonVide $f.FullName)) { continue }   # couche vide pour cette commune
        $couche = $f.BaseName -replace '^tri_', ''
        Import-Couche $f.FullName 'tri_tmp' @('-a_srs', 'EPSG:4326')
        Invoke-Sql '-c', "INSERT INTO brut.tri SELECT '$insee', '$couche', geom FROM brut.tri_tmp", '-c', 'DROP TABLE brut.tri_tmp'
    }

    # Batiments : les doublons entre communes voisines sont retires dans 2_charger.sql
    foreach ($f in Get-ChildItem "$donnees\batiments\*.geojson") {
        Import-Couche $f.FullName 'batiment' @('-a_srs', 'EPSG:2154', '--config', 'PG_USE_COPY', 'YES')
    }

    # CatNat : du JSON vers des lignes de CSV, regroupees pour toutes les communes
    $lignesCatnat += ([IO.File]::ReadAllText("$donnees\catnat.json") | ConvertFrom-Json).data |
        Select-Object code_insee, code_national_catnat, libelle_risque_jo, date_debut_evt, date_fin_evt, date_publication_arrete, date_publication_jo
}

$csv = Join-Path $racine 'donnees\catnat.csv'
[IO.File]::WriteAllLines($csv, ($lignesCatnat | ConvertTo-Csv -NoTypeInformation))
Invoke-Sql '-c', 'CREATE TABLE brut.catnat (code_insee text, code_national text, risque text, date_debut text, date_fin text, date_arrete text, date_jo text)'
Invoke-Sql '-c', "\copy brut.catnat FROM '$($csv -replace '\\', '/')' CSV HEADER"

Invoke-Sql '-v', "insee=$($CodesInsee -join ',')", '-f', "$PSScriptRoot\2_charger.sql"
'Chargement termine.'
