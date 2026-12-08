param([string]$CarpetaVM = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-CareerOpsSettings -Root $CarpetaVM
$origen = Join-Path $CarpetaVM 'resultados'
$mutex = New-Object Threading.Mutex($false, (Get-CareerOpsMutexName $CarpetaVM 'scan'))
$bloqueado = $false
try {
    try { $bloqueado = $mutex.WaitOne(1000) }
    catch [Threading.AbandonedMutexException] { $bloqueado = $true }
    if (-not $bloqueado) { throw 'La VM esta trabajando. Volver a consultar cuando termine.' }
    $marca = (Get-Content -LiteralPath (Join-Path $origen 'ultima-ok') -Raw).Trim()
    if ($marca -notmatch '^\d{8}T\d{6}Z$') { throw 'Marca de corrida invalida.' }
    $utc = [datetimeoffset]::ParseExact($marca,'yyyyMMddTHHmmssZ',[cultureinfo]::InvariantCulture,[Globalization.DateTimeStyles]::AssumeUniversal)
    $zona = [TimeZoneInfo]::FindSystemTimeZoneById($config.timezone)
    $fecha = [TimeZoneInfo]::ConvertTime($utc,$zona).ToString('yyyy-MM-dd')
    $hoy = [TimeZoneInfo]::ConvertTime([DateTimeOffset]::UtcNow,$zona).ToString('yyyy-MM-dd')
    if ($fecha -ne $hoy) { throw "La corrida es del $fecha. Falta la de $hoy." }
    $registro = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $origen 'ultima.log')
    if ($registro -notmatch '(?m)^New offers added:\s*(\d+)\s*$') { throw 'Falta el resumen del escaner.' }
    $nuevas = [int]$Matches[1]
    $destino = Join-Path (Join-Path $CarpetaVM 'entregas') $marca
    New-Item -Force -ItemType Directory -Path $destino | Out-Null
    foreach ($archivo in 'pipeline.md','ultima.log','respaldo.tar.gz.gpg') {
        $desde = Join-Path $origen $archivo
        $hasta = Join-Path $destino $archivo
        if ((Get-Item -LiteralPath $desde).Length -eq 0) { throw "Archivo vacio: $archivo." }
        if (-not (Test-Path -LiteralPath $hasta)) {
            Copy-Item -LiteralPath $desde -Destination "$hasta.partial" -Force
            Move-Item -LiteralPath "$hasta.partial" -Destination $hasta -Force
        }
        if ((Get-FileHash -LiteralPath $desde).Hash -ne (Get-FileHash -LiteralPath $hasta).Hash) {
            throw "La copia de $archivo no coincide con el original."
        }
    }
    $respaldo = Join-Path $destino 'respaldo.tar.gz.gpg'
    [ordered]@{ corrida=$marca; fecha=$fecha; nuevas=$nuevas; directorio=$destino; bytes=(Get-Item -LiteralPath $respaldo).Length; md5=(Get-FileHash -Algorithm MD5 -LiteralPath $respaldo).Hash; sha256=(Get-FileHash -LiteralPath $respaldo).Hash } | ConvertTo-Json
} finally {
    if ($bloqueado) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
