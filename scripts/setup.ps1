# Cree le reseau bis_network et lance les 2 conteneurs Nginx
# Usage depuis la racine du projet : .\scripts\setup.ps1

docker network inspect bis_network *> $null
if ($LASTEXITCODE -ne 0) { docker network create bis_network }

docker build -t bis-nginx ./nginx

docker rm -f nginx1 nginx2 *> $null

docker run -d --name nginx1 --hostname nginx1 --network bis_network `
  -p 8081:80 -p 8441:443 bis-nginx

docker run -d --name nginx2 --hostname nginx2 --network bis_network `
  -p 8082:80 -p 8442:443 bis-nginx

docker ps