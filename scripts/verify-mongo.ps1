# Requetes de verification (pour les captures du rapport)
Write-Host "`n--- Collections ---"
docker exec mongodb mongosh --quiet bis_db --eval "db.getCollectionNames()"
Write-Host "`n--- Nombre de restaurants (attendu : 3772) ---"
docker exec mongodb mongosh --quiet bis_db --eval "db.restaurants.countDocuments()"
Write-Host "`n--- Un document ---"
docker exec mongodb mongosh --quiet bis_db --eval "db.restaurants.findOne({}, {_id:0, name:1, borough:1, cuisine:1})"
Write-Host "`n--- Restaurants par quartier ---"
docker exec mongodb mongosh --quiet bis_db --eval "db.restaurants.aggregate([{`$group:{_id:'`$borough',total:{`$sum:1}}},{`$sort:{total:-1}}]).toArray()"
Write-Host "`n--- Conteneur dans bis_network ---"
docker network inspect bis_network --format "{{range .Containers}}{{.Name}} {{.IPv4Address}}{{println}}{{end}}"
docker ps --filter name=mongodb