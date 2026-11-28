
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DataFile = Join-Path $ProjectRoot "mongo\data\restaurants.json"

Write-Host "`n=== MongoDB Automated Setup ===" -ForegroundColor Cyan

# 1. Docker
& docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Docker Desktop is not running." }

# 2. Reseau
$net = & docker network ls --filter "name=^bis_network$" --format "{{.Name}}"
if ($net -notcontains "bis_network") {
    & docker network create bis_network | Out-Null
    Write-Host "Reseau bis_network cree." -ForegroundColor Green
}

# 3. Volume de donnees (persistance)
$vol = & docker volume ls --filter "name=^mongo_data$" --format "{{.Name}}"
if ($vol -notcontains "mongo_data") {
    & docker volume create mongo_data | Out-Null
}

# 4. Conteneur MongoDB (port 27017 expose sur le localhost uniquement)
$Existing = & docker ps -a --filter "name=^mongodb$" --format "{{.Names}}"
if ($Existing -contains "mongodb") {
    & docker start mongodb | Out-Null
    Write-Host "Conteneur mongodb deja existant : demarre." -ForegroundColor Yellow
}
else {
    & docker run -d `
        --name mongodb `
        --hostname mongodb `
        --restart unless-stopped `
        --network bis_network `
        -p 127.0.0.1:27017:27017 `
        -v mongo_data:/data/db `
        mongo:7
    if ($LASTEXITCODE -ne 0) { throw "Could not create MongoDB container." }
}

# 5. Attendre que MongoDB soit pret
Write-Host "Attente de MongoDB..."
$ready = $false
for ($i = 0; $i -lt 30; $i++) {
    $r = & docker exec mongodb mongosh --quiet --eval "db.runCommand({ping:1}).ok" 2>$null
    if ($LASTEXITCODE -eq 0 -and "$r".Trim() -eq "1") { $ready = $true; break }
    Start-Sleep -Seconds 2
}
if (-not $ready) { throw "MongoDB did not become ready. Voir : docker logs mongodb" }

# 6. Import de restaurants.json dans la collection restaurants (base bis_db)
& docker cp $DataFile mongodb:/tmp/restaurants.json
& docker exec mongodb mongoimport --db bis_db --collection restaurants `
    --file /tmp/restaurants.json --drop
if ($LASTEXITCODE -ne 0) { throw "Import failed." }

# 7. Verification
Write-Host "`nNombre de documents :" -ForegroundColor Cyan
& docker exec mongodb mongosh --quiet bis_db --eval "db.restaurants.countDocuments()"
Write-Host "`nMongoDB pret : mongodb://localhost:27017 (reseau interne : mongodb://mongodb:27017)" -ForegroundColor Green