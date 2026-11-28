
# ==========================================
# Jenkins Setup - Integration SI Project
# Member 2
# ==========================================

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$JenkinsFolder = Join-Path $ProjectRoot "jenkins"

Write-Host "`n=== Jenkins Automated Setup ===" -ForegroundColor Cyan

# 1. Check Docker
Write-Host "`n[1/6] Checking Docker..."

& docker info *> $null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Desktop is not running."
}

# 2. Check project network
Write-Host "`n[2/6] Checking network..."

& docker network inspect bis_network *> $null
if ($LASTEXITCODE -ne 0) {
    throw "Network bis_network does not exist. Run setup.ps1 first."
}

Write-Host "Network bis_network exists." -ForegroundColor Green

# 3. Create persistent volumes if necessary
Write-Host "`n[3/6] Checking volumes..."

foreach ($Volume in @("jenkins_home", "jenkins_workspace")) {
    & docker volume inspect $Volume *> $null

    if ($LASTEXITCODE -ne 0) {
        & docker volume create $Volume

        if ($LASTEXITCODE -ne 0) {
            throw "Could not create volume $Volume."
        }
    }
    else {
        Write-Host "Volume already exists: $Volume"
    }
}

# 4. Check existing Jenkins container
Write-Host "`n[4/6] Checking Jenkins container..."

$Existing = & docker ps -a --filter "name=^/jenkins$" --format "{{.Names}}"

if ($Existing -contains "jenkins") {
    $Running = & docker ps --filter "name=^/jenkins$" --format "{{.Names}}"

    if ($Running -contains "jenkins") {
        Write-Host "Jenkins is already running." -ForegroundColor Green
    }
    else {
        & docker start jenkins
        if ($LASTEXITCODE -ne 0) {
            throw "Could not start Jenkins."
        }
    }

    Write-Host "Jenkins URL: http://localhost:8083"
    exit 0
}

# 5. Ask for administrator credentials
Write-Host "`n[5/6] Jenkins administrator configuration..."

$AdminId = Read-Host "Choose a Jenkins administrator username"

if ([string]::IsNullOrWhiteSpace($AdminId)) {
    throw "Administrator username cannot be empty."
}

$SecurePassword = Read-Host "Choose a Jenkins administrator password" -AsSecureString

if ($SecurePassword.Length -lt 8) {
    throw "Password must contain at least 8 characters."
}

$BSTR = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecurePassword)

try {
    $PlainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($BSTR)

    # 6. Build image and create container
    Write-Host "`n[6/6] Building Jenkins image..."

    & docker build -t bis-jenkins $JenkinsFolder

    if ($LASTEXITCODE -ne 0) {
        throw "Jenkins image build failed."
    }

    # Check required ports
    foreach ($Port in @(8083, 50000)) {
        $Connection = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue

        if ($Connection) {
            throw "Port $Port is already in use."
        }
    }

    Write-Host "Creating Jenkins container..."

    & docker run -d `
        --name jenkins `
        --restart unless-stopped `
        --group-add 0 `
        --network bis_network `
        -p 8083:8080 `
        -p 50000:50000 `
        -v jenkins_home:/var/jenkins_home `
        -v jenkins_workspace:/var/jenkins_workspace `
        -v //var/run/docker.sock:/var/run/docker.sock `
        -e "JENKINS_ADMIN_ID=$AdminId" `
        -e "JENKINS_ADMIN_PASSWORD=$PlainPassword" `
        bis-jenkins

    if ($LASTEXITCODE -ne 0) {
        throw "Could not create Jenkins container."
    }
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)
    $PlainPassword = $null
    $SecurePassword = $null
}

Write-Host "`nJenkins setup completed!" -ForegroundColor Green
Write-Host "Jenkins URL: http://localhost:8083"
Write-Host "Administrator: $AdminId"
Write-Host "Docker network: bis_network"
