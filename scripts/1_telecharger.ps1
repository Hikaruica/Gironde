# Etape 1 : telecharge les donnees publiques de chaque commune de parametres.ps1,
# dans un sous-dossier par commune : donnees\33063, donnees\33314, etc.
# Une commune deja telechargee est sautee. Pour la retelecharger, supprime son sous-dossier.
$ErrorActionPreference = 'Stop'
$racine = Split-Path $PSScriptRoot
. "$racine\parametres.ps1"
$inv = [cultureinfo]::InvariantCulture

function Get-Fichier($url, $fichier) {
    curl.exe -sSfL --retry 4 -m 300 -o $fichier $url
    if ($LASTEXITCODE -ne 0) { throw "Echec du telechargement de $url" }
    "{0,-45} {1,8:N0} Ko" -f (Split-Path $fichier -Leaf), ((Get-Item $fichier).Length / 1KB)
}

foreach ($insee in $CodesInsee) {
    $donnees = Join-Path $racine "donnees\$insee"
    if (Test-Path "$donnees\fini.txt") { "Commune $insee deja telechargee, on passe."; continue }
    "=== Commune $insee"
    New-Item -ItemType Directory -Force $donnees, "$donnees\tri", "$donnees\batiments" | Out-Null

    # Contour de la commune (API Carto de l'IGN)
    Get-Fichier "https://apicarto.ign.fr/api/cadastre/commune?code_insee=$insee" "$donnees\commune.geojson"
    $texte = [IO.File]::ReadAllText("$donnees\commune.geojson")
    if ($texte -notmatch '"coordinates"') { throw "Commune $insee introuvable, verifie le code INSEE dans parametres.ps1" }

    # Arretes de catastrophe naturelle (API Georisques)
    Get-Fichier "https://georisques.gouv.fr/api/v1/gaspar/catnat?code_insee=$insee&page=1&page_size=500" "$donnees\catnat.json"
    $texteCatnat = [IO.File]::ReadAllText("$donnees\catnat.json")
    if ($texteCatnat.TrimStart().StartsWith('<')) { throw 'Georisques a renvoye une page web au lieu des donnees : le site est sans doute ferme ou en panne. Reessaie plus tard.' }
    $catnat = $texteCatnat | ConvertFrom-Json
    if ($catnat.total_pages -gt 1) { throw "La liste CatNat de $insee tient sur plusieurs pages, le script doit etre adapte" }

    # Rectangle qui entoure la commune, calcule a partir de son contour, en latitude puis longitude
    $points = [regex]::Matches($texte, '\[(-?[\d.]+),(-?[\d.]+)\]')
    $lon = $points | ForEach-Object { [double]::Parse($_.Groups[1].Value, $inv) } | Measure-Object -Minimum -Maximum
    $lat = $points | ForEach-Object { [double]::Parse($_.Groups[2].Value, $inv) } | Measure-Object -Minimum -Maximum
    $rect = [string]::Format($inv, '{0:F4},{1:F4},{2:F4},{3:F4},urn:ogc:def:crs:EPSG::4326',
        $lat.Minimum - 0.005, $lon.Minimum - 0.005, $lat.Maximum + 0.005, $lon.Maximum + 0.005)
    "Rectangle de recherche : $rect"

    # Zones inondables du TRI (WFS Georisques), une couche par type d'alea et par scenario
    foreach ($couche in '01_01FOR', '01_02MOY', '01_03MCC', '01_04FAI', '02_01FOR', '02_02MOY', '02_04FAI', '03_01FOR', '03_02MOY', '03_03MCC', '03_04FAI') {
        Get-Fichier "https://www.georisques.gouv.fr/services?SERVICE=WFS&VERSION=2.0.0&REQUEST=GetFeature&TYPENAMES=ms:ALEA_SYNT_${couche}_FXX&BBOX=$rect" "$donnees\tri\tri_$couche.gml"
    }

    # Perimetres des PPRI (WFS Georisques)
    Get-Fichier "https://mapsref.brgm.fr/wxs/georisques/risques?SERVICE=WFS&VERSION=2.0.0&REQUEST=GetFeature&TYPENAMES=ms:PPRN_PERIMETRE_INOND&BBOX=$rect" "$donnees\ppri.gml"
    if (-not (Select-String -Path "$donnees\ppri.gml" -Pattern '<wfs:member>' -Quiet)) {
        "ATTENTION : aucun perimetre de PPRI trouve autour de la commune $insee."
    }

    # Batiments de la BD TOPO (WFS de la Geoplateforme), par paquets de 5000
    $base = "https://data.geopf.fr/wfs/ows?SERVICE=WFS&VERSION=2.0.0&REQUEST=GetFeature&TYPENAMES=BDTOPO_V3:batiment&BBOX=$rect"
    $total = [int]([regex]::Match(((curl.exe -sSfL "$base&RESULTTYPE=hits") -join ''), 'numberMatched="(\d+)"').Groups[1].Value)
    if ($total -eq 0) { throw "Aucun batiment annonce par le service pour $insee" }
    "Batiments a telecharger : $total"
    Remove-Item "$donnees\batiments\*.geojson"
    for ($debut = 0; $debut -lt $total; $debut += 5000) {
        Get-Fichier "$base&OUTPUTFORMAT=application/json&SRSNAME=EPSG:2154&SORTBY=cleabs&COUNT=5000&STARTINDEX=$debut" ("$donnees\batiments\batiments_{0:D6}.geojson" -f $debut)
    }

    # Marque la commune comme terminee
    Set-Content "$donnees\fini.txt" (Get-Date -Format 'yyyy-MM-dd HH:mm')
}
'Telechargement termine.'
