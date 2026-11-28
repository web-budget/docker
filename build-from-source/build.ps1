# Constrói as duas imagens Docker do webBudget a partir do código-fonte do monorepo:
#   - server: imagem Spring Boot por Cloud Native Buildpacks (via Gradle)
#   - client: SPA Vue servida pelo nginx (via docker build)
#
# Pré-requisitos: Git, Docker ligado (o build do server gera o jOOQ num Postgres do Testcontainers) e um JDK 25 para o Gradle wrapper.
#
# Variáveis (no ambiente ou no .env desta pasta):
#   WEBBUDGET_REF     branch ou tag do monorepo a baixar (padrão: main); também é a versão mostrada no menu lateral
#   WEBBUDGET_SOURCE  caminho de um clone local do monorepo; quando informado, nada é baixado e esse código é usado como está
#
# Uso: ./build-from-source/build.ps1 (ou: cd build-from-source; ./build.ps1)
$ErrorActionPreference = 'Stop'

function Read-EnvFile([string]$name) {
    $file = Join-Path $PSScriptRoot '.env'
    if (-not (Test-Path $file)) { return '' }
    $value = ''
    foreach ($line in Get-Content $file) {
        if ($line -match "^\s*$([regex]::Escape($name))\s*=\s*(.*)$") { $value = $Matches[1] }
    }
    $value = $value.Trim()
    if ($value -match '^"([^"]*)"') { return $Matches[1] }
    if ($value -match "^'([^']*)'") { return $Matches[1] }
    return ($value -replace '\s+#.*$', '').Trim()
}

function Get-Setting([string]$name, [string]$default) {
    $fromEnv = [Environment]::GetEnvironmentVariable($name)
    if ($fromEnv) { return $fromEnv }
    $fromFile = Read-EnvFile $name
    if ($fromFile) { return $fromFile }
    return $default
}

$serverTag = Get-Setting 'SERVER_IMAGE_TAG' 'latest'
$clientTag = Get-Setting 'CLIENT_IMAGE_TAG' 'latest'
$webPort   = Get-Setting 'WEB_PORT' '8080'
$ref       = Get-Setting 'WEBBUDGET_REF' ''
$source    = Get-Setting 'WEBBUDGET_SOURCE' ''
$monorepoUrl = 'https://github.com/web-budget/monorepo.git'

if ($source) {
    $sourceFromEnv = [Environment]::GetEnvironmentVariable('WEBBUDGET_SOURCE')
    $base = if ($sourceFromEnv) { (Get-Location).Path } else { $PSScriptRoot }
    if (-not [IO.Path]::IsPathRooted($source)) { $source = Join-Path $base $source }
}

$faltando = @()

if (-not $source -and -not (Get-Command git -ErrorAction SilentlyContinue)) {
    $faltando += 'Git não encontrado: instale o Git para baixar o código do webBudget.'
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    $faltando += 'Docker não encontrado: instale o Docker e deixe-o ligado.'
}
else {
    $ErrorActionPreference = 'Continue'
    docker info *> $null
    $dockerLigado = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = 'Stop'
    if (-not $dockerLigado) {
        $faltando += 'Docker desligado: ligue o Docker antes de construir as imagens.'
    }
}

$javaBin = 'java'
if ($env:JAVA_HOME) { $javaBin = Join-Path $env:JAVA_HOME 'bin/java' }
if ($env:JAVA_HOME -and -not (Get-Command $javaBin -ErrorAction SilentlyContinue)) {
    $faltando += "JAVA_HOME ($env:JAVA_HOME) não tem bin/java: aponte-o para um JDK 25 ou apague a variável."
}
elseif (-not (Get-Command $javaBin -ErrorAction SilentlyContinue)) {
    $faltando += 'JDK não encontrado: instale um JDK 25 e deixe o java no PATH ou no JAVA_HOME.'
}
else {
    $ErrorActionPreference = 'Continue'
    $javaOutput = (& $javaBin -version 2>&1 | Out-String)
    $ErrorActionPreference = 'Stop'
    $javaMajor = 0
    if ($javaOutput -match 'version "(\d+)') { $javaMajor = [int]$Matches[1] }
    if ($javaMajor -lt 25) {
        $faltando += "JDK $javaMajor encontrado, mas o Gradle wrapper do server precisa de um JDK 25."
    }
}

if ($source -and -not ((Test-Path (Join-Path $source 'server')) -and (Test-Path (Join-Path $source 'client')))) {
    $faltando += "WEBBUDGET_SOURCE ($source) não é um clone do monorepo: faltam as pastas server/ e client/."
}

if ($faltando.Count -gt 0) {
    [Console]::Error.WriteLine('Não dá para construir ainda:')
    foreach ($item in $faltando) { [Console]::Error.WriteLine("  - $item") }
    exit 1
}

if ($source) {
    $codigo = (Resolve-Path $source).Path
    $versao = if ($ref) { $ref } else { 'local' }
    Write-Host "==> Usando o código local em $codigo"
}
else {
    $versao = if ($ref) { $ref } else { 'main' }
    $codigo = Join-Path $PSScriptRoot '.source'
    Write-Host "==> Baixando o monorepo ($versao) em build-from-source/.source"
    if (Test-Path $codigo) { Remove-Item -Recurse -Force $codigo }
    $ErrorActionPreference = 'Continue'
    git clone --depth 1 --branch $versao $monorepoUrl $codigo
    $cloneOk = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = 'Stop'
    if (-not $cloneOk) {
        [Console]::Error.WriteLine("Não foi possível baixar a branch ou tag '$versao' de $monorepoUrl.")
        exit 1
    }
}

Write-Host "==> Construindo a imagem do server (Gradle bootBuildImage) -> webbudget/server:$serverTag"
Push-Location (Join-Path $codigo 'server')
try {
    $ErrorActionPreference = 'Continue'
    & .\gradlew.bat bootBuildImage "--imageName=webbudget/server:$serverTag"
    $gradleOk = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = 'Stop'
    if (-not $gradleOk) { throw "gradle bootBuildImage falhou" }
}
finally { Pop-Location }

Write-Host "==> Construindo a imagem do client (docker build) -> webbudget/client:$clientTag"
$ErrorActionPreference = 'Continue'
docker build -t "webbudget/client:$clientTag" --build-arg "VITE_APP_VERSION=$versao" (Join-Path $codigo 'client')
$dockerOk = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = 'Stop'
if (-not $dockerOk) { throw "docker build falhou" }

Write-Host ""
Write-Host "Pronto. Imagens:"
Write-Host "  webbudget/server:$serverTag"
Write-Host "  webbudget/client:$clientTag"
Write-Host ""
Write-Host "Próximo passo: docker compose up -d   (a partir desta pasta, build-from-source/; depois abra http://localhost:$webPort)"
