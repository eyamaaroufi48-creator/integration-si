# Exporte un extrait de la collection en JSON pour la page HTML du membre 4
# Sortie : nginx\html\restaurants-data.json  (200 restaurants, champs utiles)
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$Out = Join-Path $ProjectRoot "nginx\html\restaurants-data.json"
$js = "JSON.stringify(db.restaurants.find({},{_id:0,name:1,borough:1,cuisine:1,'address.street':1,'address.building':1}).limit(200).toArray())"
docker exec mongodb mongosh --quiet bis_db --eval $js | Out-File -Encoding utf8 $Out
Write-Host "Fichier genere : $Out"