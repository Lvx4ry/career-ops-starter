. (Join-Path $PSScriptRoot 'Common.ps1')
function Get-CareerOpsDailyDecision {
    param([string]$CarpetaVM, [DateTimeOffset]$Ahora = [DateTimeOffset]::UtcNow)
    $config = Get-CareerOpsSettings -Root $CarpetaVM
    $zona = [TimeZoneInfo]::FindSystemTimeZoneById($config.timezone)
    $local = [TimeZoneInfo]::ConvertTime($Ahora, $zona)
    $resultados = Join-Path $CarpetaVM 'resultados'
    $completos = $true
    foreach ($nombre in 'pipeline.md','ultima.log','respaldo.tar.gz.gpg','ultima-ok') {
        $archivo = Join-Path $resultados $nombre
        if (-not (Test-Path -LiteralPath $archivo -PathType Leaf) -or (Get-Item -LiteralPath $archivo).Length -eq 0) { $completos = $false; break }
    }
    if ($completos) {
        $registro = Get-Content -LiteralPath (Join-Path $resultados 'ultima.log') -Raw
        $completos = $registro -match '(?m)^New offers added:\s*\d+\s*$'
    }
    if ($completos) {
        $marcaPath = Join-Path $resultados 'ultima-completada'
        if (-not (Test-Path -LiteralPath $marcaPath)) { $marcaPath = Join-Path $resultados 'ultima-ok' }
        $marca = (Get-Content -LiteralPath $marcaPath -Raw).Trim()
        $fecha = [DateTimeOffset]::MinValue
        $valida = [DateTimeOffset]::TryParseExact($marca, 'yyyyMMddTHHmmssZ', [cultureinfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$fecha)
        if ($valida -and [TimeZoneInfo]::ConvertTime($fecha, $zona).Date -eq $local.Date) {
            return 'completada-hoy'
        }
    }
    if (($config.weekdays_only -and $local.DayOfWeek -in @([DayOfWeek]::Saturday, [DayOfWeek]::Sunday))) { return 'fuera-de-dias-habiles' }
    if ($local.TimeOfDay -lt [TimeSpan]::Parse($config.start_time)) { return 'antes-del-horario' }
    return 'pendiente'
}
