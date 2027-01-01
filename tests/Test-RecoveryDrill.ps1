# Use a verified, extracted backup. Never point this at the running instance.
param([Parameter(Mandatory=$true)][string]$Extracted)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Extracted).Path
$archive = Join-Path $root 'host/resultados/respaldo.tar.gz.gpg'
$evaluations = Join-Path $root 'host/evaluaciones.json'
$manifest = Get-Content -LiteralPath (Join-Path $root 'manifest.json') -Encoding UTF8 -Raw | ConvertFrom-Json
function Assert-Input([string]$File,[string]$Relative) {
    $rows = @($manifest | Where-Object { ($_.path -replace '\\','/' -replace '^\./','') -eq $Relative })
    if ($rows.Count -ne 1 -or (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -ne $rows[0].sha256) {
        throw "Manifest mismatch: $Relative"
    }
}
Assert-Input $archive 'host/resultados/respaldo.tar.gz.gpg'
Assert-Input $evaluations 'host/evaluaciones.json'
$endpoint = docker context inspect --format '{{.Endpoints.docker.Host}}'
if ($LASTEXITCODE -or $endpoint -notlike 'npipe://*' -or $env:DOCKER_HOST) {
    throw 'Use a local Docker Desktop named pipe context without DOCKER_HOST.'
}
$init = Join-Path $PSScriptRoot '../scripts/windows/Initialize-Instance.ps1'
$id = 'cops-test-' + [guid]::NewGuid().ToString('N').Substring(0,12)
$base = Join-Path $env:LOCALAPPDATA $id
Write-Host "Private drill directory: $base"
foreach ($round in 1,2) {
    $project = "$id-$round"
    $dest = Join-Path $base "$round"
    & $init -Destination $dest
    Push-Location -LiteralPath $dest
    try {
        $dc = @('compose','-p',$project,'-f','docker/compose.yaml','-f','docker/recovery.yaml')
        $cfg = docker @dc config --format json
        if ($LASTEXITCODE) { throw 'Compose configuration failed' }
        $service = ($cfg -join [Environment]::NewLine | ConvertFrom-Json).services.scanner
        if ($service.network_mode -ne 'none') { throw 'Network isolation required' }
        $mount = @($service.volumes | Where-Object { $_.target -eq '/profile' })
        if ($mount.Count -ne 1 -or $mount[0].read_only -or (Split-Path $mount[0].source -Leaf) -ne 'recovered-private') {
            throw 'Invalid isolated profile mount'
        }
        docker @dc build scanner
        if ($LASTEXITCODE) { throw 'Build failed' }
        foreach ($dir in 'recovered-private','recovery-input','recovery-output') {
            New-Item -ItemType Directory -Path $dir | Out-Null
        }
        Copy-Item -LiteralPath $archive -Destination 'recovery.gpg'
        if ((Get-FileHash 'recovery.gpg').Hash -ne (Get-FileHash -LiteralPath $archive).Hash) { throw 'Copy failed' }
        Copy-Item -LiteralPath $evaluations -Destination 'recovery-input/evaluaciones.json'
        Assert-Input (Join-Path $dest 'recovery-input/evaluaciones.json') 'host/evaluaciones.json'
        $expected = @('-e','RECOVERY_EVALUATIONS=/input/evaluaciones.json')
        $override = @()
        if ($round -eq 1) { $override = $expected }
        Write-Host "Round $round - enter the GPG recovery key interactively"
        docker @dc run --rm @override scanner restore
        if ($LASTEXITCODE) { throw 'Restore failed' }
        docker @dc run --rm -T @expected scanner verify
        if ($LASTEXITCODE) { throw 'Verification failed' }
        if ($round -eq 1) {
            docker @dc run --rm -T scanner backup
            if ($LASTEXITCODE) { throw 'Backup failed' }
            $archive = Join-Path $dest 'recovery-output/respaldo.tar.gz.gpg'
            docker @dc run --rm -T @expected scanner verify
            if ($LASTEXITCODE) { throw 'Persistence failed' }
        } else {
            foreach ($name in 'voice.md','profile.yml','cv.md','criterio.txt') {
                $first = Join-Path $base "1/recovered-private/$name"
                if ((Get-FileHash $first).Hash -ne (Get-FileHash "recovered-private/$name").Hash) {
                    throw "Profile mismatch: $name"
                }
            }
        }
    } finally { Pop-Location }
}
Write-Host 'PASS: two isolated restores, profile, host evaluations and persistence. Private state retained.'
