param([string]$CarpetaVM = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-CareerOpsSettings -Root $CarpetaVM
. (Join-Path $PSScriptRoot 'Estado-diario.ps1')
. (Join-Path $PSScriptRoot 'GetOnBrd.ps1')
$portal = Get-CareerOpsPortalOptions $config
$zona = [TimeZoneInfo]::FindSystemTimeZoneById($config.timezone)
$ahora = [DateTimeOffset]::UtcNow
$local = [TimeZoneInfo]::ConvertTime($ahora, $zona)
if (($config.weekdays_only -and $local.DayOfWeek -in @([DayOfWeek]::Saturday,[DayOfWeek]::Sunday)) -or $local.TimeOfDay -lt [TimeSpan]::Parse($config.start_time)) { return }
$fecha = $local.ToString('yyyy-MM-dd')
$mutex = New-Object Threading.Mutex($false, (Get-CareerOpsMutexName $CarpetaVM 'delivery'))
try { $tomado = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $tomado = $true }
if (-not $tomado) { $mutex.Dispose(); return }
$estado = Join-Path $CarpetaVM 'entrega-estado'
New-Item -ItemType Directory -Force -Path $estado | Out-Null
$ok = Join-Path $estado "$fecha.completa.json"
$intento = Join-Path $estado "$fecha.intento.json"
try {
    if (Test-Path -LiteralPath $ok) {
        $previo = Get-Content -LiteralPath $ok -Raw | ConvertFrom-Json
        if ($previo.fecha -eq $fecha -and $previo.corrida -and $previo.estado -in @('completado','sin_novedades') -and $previo.respaldo_verificado -and $previo.respaldo_id -and ($previo.estado -eq 'sin_novedades' -or ($previo.correo_id -and $previo.correo_en_inbox))) {
            Write-Output 'Career-Ops: busqueda y entrega ya completadas hoy'; return
        }
        throw 'La marca de entrega está incompleta; revisar antes de repetir.'
    }
    if (Test-Path -LiteralPath $intento) {
        $previo = Get-Content -LiteralPath $intento -Raw | ConvertFrom-Json
        if ([DateTimeOffset]$previo.proximo -gt $ahora) { Write-Output 'Career-Ops: esperando reintento'; return }
    }
    Assert-CareerOpsReady -Root $CarpetaVM -Config $config
    $gate = Get-Content -LiteralPath (Join-Path $CarpetaVM 'retest-completo.json') -Raw | ConvertFrom-Json
    if ($gate.estado -ne 'aprobado' -or -not $gate.autorizacion_drive) { throw 'Falta habilitación de entrega.' }
    # Persistir antes de trabajar evita un bucle si el proceso se interrumpe.
    @{fecha=$fecha; proximo=$ahora.AddHours($config.retry_hours).ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath $intento -Encoding UTF8
    & (Join-Path $PSScriptRoot 'Ejecutar-busqueda.ps1') -CarpetaVM $CarpetaVM
    $snapshot = (& (Join-Path $PSScriptRoot 'Preparar-entrega.ps1') -CarpetaVM $CarpetaVM) | ConvertFrom-Json
    if ($snapshot.fecha -ne $fecha) { throw 'La búsqueda no es del día esperado.' }
    $codex = $config.agent.executable
    if (-not $codex) {
        $paquete = Get-AppxPackage -Name OpenAI.Codex | Select-Object -First 1
        $codex = if ($paquete) { Join-Path $paquete.InstallLocation 'app\resources\codex.exe' } else { (Get-Command codex -ErrorAction Stop).Source }
    }
    if (-not (Test-Path -LiteralPath $codex)) { throw 'No se encontró el Codex instalado.' }
    $stamp = [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ')
    $salida = Join-Path $estado "$stamp.respuesta.json"
    $eventos = Join-Path $estado "$stamp.eventos.jsonl"
    $errores = Join-Path $estado "$stamp.stderr.log"
    $base = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Entrega-autonoma.txt') -Raw -Encoding UTF8
    if ($portal) { $base += "`n" + $portal.Instructions }
    $prompt = $base + "`n`nDATOS DE ESTA CORRIDA (generados localmente):`n" + ($snapshot | ConvertTo-Json -Compress) + "`nCarpetaVM: $CarpetaVM"
    $argsCodex = @($config.agent.arguments) + @('-C',$CarpetaVM,'--json','--output-schema',(Join-Path $PSScriptRoot 'Entrega-schema.json'),'-o',$salida,'-')
    $OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $oldPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    if ($portal) { $argsCodex = $portal.Arguments + $argsCodex }
    try { $prompt | & $codex @argsCodex 1> $eventos 2> $errores; $codigo = $LASTEXITCODE }
    finally { $ErrorActionPreference = $oldPreference }
    if ($codigo -ne 0 -or -not (Test-Path -LiteralPath $salida)) { throw "La entrega autónoma no terminó. Ver $errores" }
    $respuesta = Get-Content -LiteralPath $salida -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($respuesta.fecha -ne $fecha -or $respuesta.corrida -ne $snapshot.corrida -or $respuesta.estado -notin @('completado','sin_novedades') -or -not $respuesta.respaldo_verificado -or -not $respuesta.respaldo_id) { throw "Entrega sin confirmar: $($respuesta.detalle)" }
    if ($respuesta.estado -eq 'completado' -and (-not $respuesta.correo_id -or -not $respuesta.correo_en_inbox)) { throw 'El correo no tiene recepción confirmada.' }
    Copy-Item -LiteralPath $salida -Destination "$ok.partial" -Force
    Move-Item -LiteralPath "$ok.partial" -Destination $ok -Force
    Write-Output 'Career-Ops: rutina diaria completada'
} catch {
    Add-Content -LiteralPath (Join-Path $estado 'errores.log') -Value ("$(Get-Date -Format o) $_")
    # Errores persistentes (incluido cupo) no deben consumir uso cada media hora.
    @{fecha=$fecha; proximo=[DateTimeOffset]::UtcNow.AddHours($config.retry_hours).ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath $intento -Encoding UTF8
    throw
} finally {
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
