[CmdletBinding()]
param(
    [ValidateSet('Start', 'Stop', 'Status', 'Logs')]
    [string]$Action = 'Start'
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$envFile = Join-Path $repo '.env.windows'
$onebox = Join-Path $repo 'deploy/onebox'
$url = 'http://127.0.0.1:8801'

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Install Docker Desktop for Windows with the WSL 2 backend, then start it.'
}
$dockerOS = docker info --format '{{.OSType}}'
if ($LASTEXITCODE -ne 0 -or $dockerOS -ne 'linux') {
    throw 'Start Docker Desktop and select Linux containers.'
}

function Set-LocalConfig {
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    function New-Key([int]$Size = 32, [switch]$Base64) {
        $bytes = New-Object byte[] $Size
        $random.GetBytes($bytes)
        if ($Base64) { return [Convert]::ToBase64String($bytes) }
        return [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
    }

    $temp = "$envFile.$([Guid]::NewGuid().ToString('N'))"
    try {
        $settings = @"
FOS_DOMAIN=127.0.0.1
FOS_TLS=internal
BASE_URL=$url
APP_URL=$url
FOUNDEROS_API_URL=$url
FOS_WORKER_PUBLIC_URL=$url
ALLOWED_ORIGINS=$url
SECRET_KEY=$(New-Key)
TOKEN_ENCRYPTION_KEY=$(New-Key -Base64)
REDIS_KEY_HMAC_SECRET=$(New-Key)
INTERNAL_API_SECRET=$(New-Key)
WEBHOOK_SIGNING_SECRET=$(New-Key)
POSTGRES_PASSWORD=$(New-Key)
MIGRATE_DATABASE_URL=postgres://fos_migrator:$(New-Key)@postgres:5432/founderos?sslmode=disable
DATABASE_URL=postgres://bos_app:$(New-Key)@postgres:5432/founderos?sslmode=disable
FOS_DATABASE_URL=postgres://fos_app:$(New-Key)@postgres:5432/founderos?sslmode=disable
OPTIMAL_BOOTSTRAP_KEY=oe_$(New-Key 12)_$(New-Key 24)
OE_CONNECTOR_KEY=$(New-Key)
"@
        [IO.File]::WriteAllText($temp, "$settings`n", [Text.Encoding]::ASCII)
        try { [IO.File]::Move($temp, $envFile) }
        catch [IO.IOException] {
            if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) { throw }
        }
    } finally {
        $random.Dispose()
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
    }
}

if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
    if ($Action -ne 'Start') {
        Write-Host 'Run Start before managing the local FounderOS stack.'
        return
    }
    Set-LocalConfig
}

$composeArgs = @('compose', '--project-name', 'founderos-windows', '--env-file', $envFile,
    '-f', (Join-Path $onebox 'compose.yml'), '-f', (Join-Path $onebox 'compose.windows.yml'))

switch ($Action) {
    'Start' {
        docker @composeArgs up -d --build --wait --wait-timeout 300 api
        if ($LASTEXITCODE -ne 0) { throw 'FounderOS failed to start. Run this script with -Action Logs.' }
        Write-Host "FounderOS is ready. Open $url and create the owner account."
    }
    'Stop'   { docker @composeArgs down }
    'Status' { docker @composeArgs ps -a }
    'Logs'   { docker @composeArgs logs --tail 100 }
}
if ($LASTEXITCODE -ne 0) { throw "Docker Compose returned exit code $LASTEXITCODE." }
